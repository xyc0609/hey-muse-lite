import AVFoundation
import CoreAudio
import Foundation
import WakeBridge

public enum WakeError: LocalizedError {
    case missingModel, modelLoad, audioFormat, conversion, overloaded
    public var errorDescription: String? {
        switch self {
        case .missingModel: return "wake_model_missing"
        case .modelLoad: return "wake_model_load_failed"
        case .audioFormat: return "microphone_format_unavailable"
        case .conversion: return "microphone_conversion_failed"
        case .overloaded: return "audio_processing_overloaded"
        }
    }
}

/// All model and converter access is confined to this serial queue. At most two
/// microphone buffers are queued; audio is never saved or sent over a network.
private final class InferenceWorker: @unchecked Sendable {
    let queue = DispatchQueue(label: "io.heymuse.lite.kws", qos: .userInitiated)
    let slots = DispatchSemaphore(value: 2)
    private var model: OpaquePointer?
    private var converter: AVAudioConverter?
    private var stopping = false
    private var failed = false
    private var receivedAudio = false
    var onWake: (() -> Void)?
    var onFirstAudio: (() -> Void)?
    var onError: ((String) -> Void)?

    func prepare(root: URL, sensitivity: Float) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            queue.async {
                let names = ["encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx", "decoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx", "joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx", "tokens.txt", "keywords.txt"]
                guard names.allSatisfy({ FileManager.default.fileExists(atPath: root.appendingPathComponent($0).path) }) else {
                    continuation.resume(throwing: WakeError.missingModel); return
                }
                self.model = root.path.withCString { hm_wake_create($0, sensitivity) }
                if self.model == nil { continuation.resume(throwing: WakeError.modelLoad) }
                else { continuation.resume() }
            }
        }
    }

    func submit(_ input: AVAudioPCMBuffer) {
        guard slots.wait(timeout: .now()) == .success else {
            queue.async { self.fail(WakeError.overloaded) }; return
        }
        guard let copy = AVAudioPCMBuffer(pcmFormat: input.format, frameCapacity: input.frameLength) else { slots.signal(); return }
        copy.frameLength = input.frameLength
        let source = UnsafeMutableAudioBufferListPointer(input.mutableAudioBufferList)
        let destination = UnsafeMutableAudioBufferListPointer(copy.mutableAudioBufferList)
        for (src, dst) in zip(source, destination) {
            if let s = src.mData, let d = dst.mData { memcpy(d, s, Int(src.mDataByteSize)) }
        }
        queue.async {
            defer { self.slots.signal() }
            guard !self.stopping, !self.failed, let model = self.model,
                  let target = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false) else { return }
            if self.converter == nil { self.converter = AVAudioConverter(from: copy.format, to: target) }
            guard let converter = self.converter else { self.fail(WakeError.audioFormat); return }
            let capacity = AVAudioFrameCount(ceil(Double(copy.frameLength) * 16000 / copy.format.sampleRate)) + 64
            guard let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { self.fail(WakeError.conversion); return }
            var supplied = false
            var error: NSError?
            let result = converter.convert(to: output, error: &error) { _, status in
                if supplied { status.pointee = .noDataNow; return nil }
                supplied = true; status.pointee = .haveData; return copy
            }
            guard result != .error, error == nil else { self.fail(WakeError.conversion); return }
            guard let samples = output.floatChannelData?[0] else { return }
            if output.frameLength > 0, !self.receivedAudio { self.receivedAudio = true; self.onFirstAudio?() }
            var offset = 0
            while offset < Int(output.frameLength) {
                let count = min(16000, Int(output.frameLength) - offset)
                let detected = hm_wake_accept(model, samples.advanced(by: offset), Int32(count))
                if detected == 1 { self.onWake?() }
                offset += count
            }
        }
    }
    private func fail(_ error: WakeError) {
        guard !failed, !stopping else { return }; failed = true
        onError?(error.localizedDescription)
    }
    func shutdown() async {
        await withCheckedContinuation { continuation in
            queue.async {
                self.stopping = true; self.converter = nil
                if let model = self.model { hm_wake_destroy(model) }; self.model = nil
                self.onWake = nil; self.onError = nil; self.onFirstAudio = nil
                continuation.resume()
            }
        }
    }
}

@MainActor public final class WakeListener {
    private var engine: AVAudioEngine?
    private var worker: InferenceWorker?
    private var requestID = UUID()
    private var inputDevice: AudioDeviceID = 0
    private var inputRate: Double = 0
    private var inputChannels: AVAudioChannelCount = 0
    public private(set) var capturing = false
    public var onWake: (() -> Void)?
    public var onState: ((String) -> Void)?
    public init() {}

    private static func defaultInputDevice() -> AudioDeviceID {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultInputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var value: AudioDeviceID = 0
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &value) == noErr else { return 0 }
        return value
    }
    /// Ignore delayed notifications from retired engines and harmless startup
    /// notifications. Recreating a healthy engine on its own notification loops.
    public func needsReconfiguration(_ object: Any?) -> Bool {
        guard let changed = object as? AVAudioEngine, let engine, changed === engine, capturing else { return false }
        let format = engine.inputNode.outputFormat(forBus: 0)
        return !engine.isRunning || format.sampleRate != inputRate || format.channelCount != inputChannels || Self.defaultInputDevice() != inputDevice
    }

    public func setEnabled(_ enabled: Bool, modelURL: URL, sensitivity: Float) async {
        let id = UUID(); requestID = id
        // Release the hardware immediately, then drain and destroy inference.
        if let engine { engine.inputNode.removeTap(onBus: 0); engine.stop(); engine.reset() }
        engine = nil; capturing = false
        let previous = worker; worker = nil
        if let previous { await previous.shutdown() }
        guard requestID == id else { return }
        guard enabled else { onState?("stopped"); return }
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else { onState?("microphone_permission_required"); return }
        onState?("loading")
        let next = InferenceWorker()
        do { try await next.prepare(root: modelURL, sensitivity: sensitivity) }
        catch { await next.shutdown(); if requestID == id { onState?(error.localizedDescription) }; return }
        guard requestID == id, !Task.isCancelled else { await next.shutdown(); return }
        next.onWake = { [weak self] in Task { @MainActor in
            guard let self, self.requestID == id, self.capturing else { return }; self.onWake?()
        } }
        next.onFirstAudio = { [weak self] in Task { @MainActor in
            guard let self, self.requestID == id, self.capturing else { return }; self.onState?("listening")
        } }
        next.onError = { [weak self] code in Task { @MainActor in
            guard let self, self.requestID == id else { return }
            await self.setEnabled(false, modelURL: modelURL, sensitivity: sensitivity)
            self.onState?(code)
        } }
        let audio = AVAudioEngine()
        let format = audio.inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            await next.shutdown(); onState?("microphone_format_unavailable"); return
        }
        audio.inputNode.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in next.submit(buffer) }
        inputDevice = Self.defaultInputDevice(); inputRate = format.sampleRate; inputChannels = format.channelCount
        do { try audio.start() }
        catch {
            audio.inputNode.removeTap(onBus: 0); audio.stop(); await next.shutdown()
            onState?("microphone_start_failed"); return
        }
        engine = audio; worker = next; capturing = true
    }
}
