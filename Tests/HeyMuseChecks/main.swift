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
