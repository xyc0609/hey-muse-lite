import Foundation
import HeyMuseCore
var checks = 0
func check(_ condition: @autoclosure () -> Bool, _ message: String) {
 guard condition() else { fputs("FAIL: \(message)\n", stderr); exit(1) }; checks += 1
}
let folder = FileManager.default.temporaryDirectory.appendingPathComponent("heymuse-lock-check-" + UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }
var lock: ExecutionLock? = try ExecutionLock(url: folder.appendingPathComponent("call.lock"))
var rejected = false
do { _ = try ExecutionLock(url: folder.appendingPathComponent("call.lock")) }
catch ExecutionLock.LockError.busy { rejected = true }
check(rejected, "second executor cannot acquire existing lock")
lock = nil
let next = try ExecutionLock(url: folder.appendingPathComponent("call.lock"))
withExtendedLifetime(next) { check(true, "lock released on owner deinit") }
_ = lock

print("PASS: \(checks) execution lock checks")

// Exercise the asynchronous startup wait without opening a user's Muse or mic.
var probes = 0
let cold = await MuseReadiness.wait(timeout: 1, pollNanoseconds: 1_000_000) {
    probes += 1
    return probes < 4 ? .waiting : .ready
}
check(cold == .ready && probes == 4, "cold launch waits through missing/disabled controls")
let warm = await MuseReadiness.wait { .ready }
check(warm == .ready, "warm launch is immediately ready")
let active = await MuseReadiness.wait { .inCall }
check(active == .inCall, "existing call does not authorize a new press")
let connecting = await MuseReadiness.wait { .connecting }
check(connecting == .connecting, "existing connection does not authorize a new press")
let exited = await MuseReadiness.wait { .terminated }
check(exited == .terminated, "exit during launch is terminal")
let timeout = await MuseReadiness.wait(timeout: 0.01, pollNanoseconds: 1_000_000) { .waiting }
check(timeout == .timedOut, "unready login/window times out without a press")
let cancelled = Task { await MuseReadiness.wait(timeout: 1, pollNanoseconds: 1_000_000) { .waiting } }
cancelled.cancel()
let cancelledResult = await cancelled.value
check(cancelledResult == .cancelled, "cancelled preparation cannot become ready")
let duringWait = Task { await MuseReadiness.wait(timeout: 1, pollNanoseconds: 100_000_000) { .waiting } }
try await Task.sleep(nanoseconds: 5_000_000)
duringWait.cancel()
let duringWaitResult = await duringWait.value
check(duringWaitResult == .cancelled, "off/sleep cancellation interrupts readiness wait")
print("PASS: 8 Muse startup readiness checks")

var warmup = MuseWarmup(startedAt: 0, coldStart: true)
check(!warmup.ready(nativeControl: true, interface: false, now: 1), "native toolbar alone is not ready")
check(!warmup.ready(nativeControl: true, interface: true, now: 5), "visible UI cannot skip cold grace period")
check(!warmup.ready(nativeControl: true, interface: true, now: 11), "cold startup does not call early")
check(warmup.ready(nativeControl: true, interface: true, now: 12), "cold grace plus stable UI permits a request")
check(!warmup.ready(nativeControl: false, interface: true, now: 13), "disabled call control resets stable evidence")
check(!warmup.ready(nativeControl: true, interface: true, now: 14), "returning control needs a new stable interval")
check(warmup.ready(nativeControl: true, interface: true, now: 16), "stable recovery permits request")
var warmWindow = MuseWarmup(startedAt: 100, coldStart: false)
check(!warmWindow.ready(nativeControl: true, interface: true, now: 100), "warm window still needs readiness stability")
check(warmWindow.ready(nativeControl: true, interface: true, now: 102), "warm reopen does not pay cold delay")
print("PASS: 9 Muse UI warmup checks")

var detected = MuseWarmup(startedAt: 0, coldStart: true)
check(!detected.ready(nativeControl: true, interface: true, documentLoaded: true, composer: true, now: 3), "detected UI needs stability")
check(detected.ready(nativeControl: true, interface: true, documentLoaded: true, composer: true, now: 4), "observed loaded interactive UI skips fixed cold grace")
check(detected.usedObservedReadiness, "report detected readiness truthfully")
var loading = MuseWarmup(startedAt: 0, coldStart: true)
check(!loading.ready(nativeControl: true, interface: true, documentLoaded: false, composer: true, now: 20), "explicitly loading document never becomes ready by timeout")
check(!loading.ready(nativeControl: true, interface: true, documentLoaded: true, composer: false, now: 21), "disabled composer is not ready")
check(!loading.ready(nativeControl: true, interface: true, documentLoaded: true, composer: true, busy: true, now: 22), "busy document is not ready")
check(!loading.ready(nativeControl: true, interface: true, documentLoaded: true, composer: true, now: 23), "cleared busy starts stability again")
check(loading.ready(nativeControl: true, interface: true, documentLoaded: true, composer: true, now: 24), "stable observed readiness permits call")
var unsupported = MuseWarmup(startedAt: 0, coldStart: true)
check(!unsupported.ready(nativeControl: true, interface: true, now: 5), "missing attributes do not claim detected readiness")
check(unsupported.ready(nativeControl: true, interface: true, now: 12), "missing attributes preserve tested fallback")
check(!unsupported.usedObservedReadiness, "fallback must not be advertised as detected readiness")
print("PASS: 11 adaptive readiness checks")
