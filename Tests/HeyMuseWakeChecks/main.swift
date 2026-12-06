import AVFoundation
import Foundation
import HeyMuseWake
import WakeBridge

func check(_ condition: @autoclosure () -> Bool, _ label: String) {
    guard condition() else { fputs("FAIL: \(label)\n", stderr); exit(1) }
}
var policy = ListeningPolicy()
policy.saverEnabled = true; policy.restoreOnAC = false
policy.update(percent: 20, onAC: false); check(!policy.batteryAllowsListening, "stop at threshold")
policy.update(percent: 30, onAC: false); check(!policy.batteryAllowsListening, "retain stopped between thresholds")
policy.update(percent: 40, onAC: false); check(policy.batteryAllowsListening, "resume at threshold")
policy.update(percent: 30, onAC: false); check(policy.batteryAllowsListening, "retain listening between thresholds")
policy.update(percent: 10, onAC: true); check(!policy.batteryAllowsListening, "AC override disabled")
policy.restoreOnAC = true; policy.update(percent: 10, onAC: true); check(policy.batteryAllowsListening, "AC override enabled")
policy.update(percent: nil, onAC: nil); check(policy.batteryAllowsListening, "desktop/no battery")
policy.saverEnabled = false; policy.update(percent: 5, onAC: false); check(policy.batteryAllowsListening, "saver disabled")
print("PASS: 8 independent battery policy checks")
var call = CallActivityGate()
check(call.allowsListening(busy: false, now: 0), "idle initially allows capture")
check(!call.allowsListening(busy: true, now: 1), "call pauses capture")
check(!call.allowsListening(busy: false, now: 2), "transient idle does not reopen mic")
check(!call.allowsListening(busy: true, now: 3), "activity interrupts idle timer")
check(!call.allowsListening(busy: false, now: 4), "second idle starts new timer")
check(!call.allowsListening(busy: nil, now: 7), "unknown call state retains pause")
check(!call.allowsListening(busy: false, now: 8), "unknown resets idle evidence")
check(call.allowsListening(busy: false, now: 11), "stable call end resumes capture")
print("PASS: 8 call lifecycle anti-flapping checks")
var failures = ListeningFailures()
failures.recordCall("connection_timeout_no_retry")
check(!failures.blocksListening, "call timeout does not latch listening off")
failures.recordCall("muse_exited_retry_ready")
check(!failures.blocksListening, "Command-Q exit permits another wake")
failures.recordCapture("microphone_release_unverified")
check(failures.blocksListening, "capture safety failure still blocks listening")
failures.recordCall("muse_exited_retry_ready")
check(failures.blocksListening, "Muse exit must not clear a capture failure")
failures.clearCall()
check(failures.blocksListening, "new call cannot bypass capture safety")
failures.reset()
check(!failures.blocksListening, "explicit retry clears failure state")
failures.recordCall("muse_not_installed")
check(failures.blocksListening, "missing installation still needs setup")
failures.reset()
check(!failures.blocksListening && failures.call == nil, "setup retry resets warning")
print("PASS: 8 call failure recovery checks")
if CommandLine.arguments.count == 3 {
    let root = CommandLine.arguments[1], fixture = URL(fileURLWithPath: CommandLine.arguments[2])
    let file = try AVAudioFile(forReading: fixture)
    check(file.processingFormat.sampleRate == 16000 && file.processingFormat.channelCount == 1, "fixture format")
    let pcm = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
    try file.read(into: pcm)
    for cycle in 0..<3 {
        let model = root.withCString { hm_wake_create($0, 0.5) }
        check(model != nil, "load bundled model")
        var hits = 0
        let silence = [Float](repeating: 0, count: 1600)
        for _ in 0..<100 { silence.withUnsafeBufferPointer { check(hm_wake_accept(model, $0.baseAddress, 1600) == 0, "silence does not trigger") } }
        var offset = 0
        while offset < Int(pcm.frameLength) {
            let count = min(1600, Int(pcm.frameLength) - offset)
            if hm_wake_accept(model, pcm.floatChannelData![0].advanced(by: offset), Int32(count)) == 1 { hits += 1 }
            offset += count
        }
        for _ in 0..<10 { silence.withUnsafeBufferPointer { if hm_wake_accept(model, $0.baseAddress, 1600) == 1 { hits += 1 } } }
        hm_wake_destroy(model)
        check(hits > 0, "synthetic Hey Muse recognized")
        print("PASS: native KWS load/feed/destroy cycle \(cycle + 1), synthetic detections=\(hits)")
    }
}
