import AppKit
import CoreAudio
import Foundation
import IOKit.ps

public struct PowerSnapshot: Sendable {
    public var percent: Int?
    public var onAC: Bool?
    public var charging: Bool?
    public init(percent: Int? = nil, onAC: Bool? = nil, charging: Bool? = nil) {
        self.percent = percent; self.onAC = onAC; self.charging = charging
    }
    public static func read() -> PowerSnapshot {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else {
            return .init()
        }
        for handle in list {
            guard let d = IOPSGetPowerSourceDescription(info, handle)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType else { continue }
            let current = d[kIOPSCurrentCapacityKey] as? Int
            let maximum = d[kIOPSMaxCapacityKey] as? Int
            let percentage = current.flatMap { c in maximum.flatMap { $0 > 0 ? Int((Double(c) / Double($0) * 100).rounded()) : nil } }
            return .init(percent: percentage, onAC: d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue,
                         charging: d[kIOPSIsChargingKey] as? Bool)
        }
        return .init()
    }
}

@MainActor public final class PowerObserver {
    private var source: CFRunLoopSource?
    public var onChange: ((PowerSnapshot) -> Void)?
    public init() {}
    public func start() {
        guard source == nil else { return }
        let context = Unmanaged.passUnretained(self).toOpaque()
        source = IOPSNotificationCreateRunLoopSource({ raw in
            guard let raw else { return }
            let observer = Unmanaged<PowerObserver>.fromOpaque(raw).takeUnretainedValue()
            Task { @MainActor in observer.onChange?(PowerSnapshot.read()) }
        }, context)?.takeRetainedValue()
        if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode) }
        onChange?(PowerSnapshot.read())
    }
    public func stop() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .defaultMode) }
        source = nil
    }
    deinit { if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .defaultMode) } }
}

public struct AudioInputClient: Codable, Sendable {
    public var pid: Int32
    public var bundleID: String
}
public struct MicrophoneSnapshot: Codable, Sendable {
    public var date = Date()
    public var available: Bool
    public var activeClients: [AudioInputClient]
    public var errorCode: Int32?
}

/// Read-only HAL metadata. No taps, AudioUnits, capture sessions or samples are created.
public enum MicrophoneActivity {
    private static func integer(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> (UInt32?, OSStatus) {
        var address = AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value)
        return (status == noErr ? value : nil, status)
    }
    public static func read() -> MicrophoneSnapshot {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyProcessObjectList,
                                                 mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        let system = AudioObjectID(kAudioObjectSystemObject)
        let sized = AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size)
        guard sized == noErr else { return .init(available: false, activeClients: [], errorCode: sized) }
        if size == 0 { return .init(available: true, activeClients: [], errorCode: nil) }
        var objects = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        let listed = objects.withUnsafeMutableBytes { AudioObjectGetPropertyData(system, &address, 0, nil, &size, $0.baseAddress!) }
        guard listed == noErr else { return .init(available: false, activeClients: [], errorCode: listed) }
        var clients: [AudioInputClient] = []
        var partialFailure: OSStatus?
        for object in objects {
            let (input, error) = integer(object, kAudioProcessPropertyIsRunningInput)
            guard let input else { partialFailure = error; continue }
            guard input != 0 else { continue }
            let (pid, _) = integer(object, kAudioProcessPropertyPID)
            var property = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyBundleID,
                                                       mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            var bundle: Unmanaged<CFString>?
            var stringSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
            let status = AudioObjectGetPropertyData(object, &property, 0, nil, &stringSize, &bundle)
            let identifier = status == noErr ? bundle?.takeRetainedValue() as String? : nil
            clients.append(.init(pid: Int32(bitPattern: pid ?? 0), bundleID: identifier ?? "unknown"))
        }
        return .init(available: partialFailure == nil, activeClients: clients, errorCode: partialFailure)
    }
}

@MainActor public enum SystemSettings {
    public static func accessibility() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    public static func privacy() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security")!)
    }
}
