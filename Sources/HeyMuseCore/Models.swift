import Foundation
import Darwin

public enum CallState: String, Codable, Sendable {
    case ready, launching, connecting, inCall, permissionRequired, setupRequired, error, unknown
}

public struct DiagnosticEvent: Codable, Identifiable, Sendable {
    public var id = UUID()
    public var date = Date()
    public var code: String
    public var detail: String
}

public enum AppPaths {
    public static var root: URL {
        if CommandLine.arguments.contains("--integration-test"),
           let path = ProcessInfo.processInfo.environment["HEYMUSE_TEST_DATA_DIR"] {
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("HeyMuseLite", isDirectory: true)
    }
    public static func ensure() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true,
                                              attributes: [.posixPermissions: 0o700])
    }
}

@MainActor public final class Store {
    public private(set) var events: [DiagnosticEvent]
    private let eventsURL = AppPaths.root.appendingPathComponent("diagnostics.json")
    public init() {
        events = (try? Data(contentsOf: eventsURL)).flatMap { try? JSONDecoder().decode([DiagnosticEvent].self, from: $0) } ?? []
    }
    public func log(_ code: String, _ detail: String = "") {
        // Only fixed operational codes and bounded diagnostics; callers never pass AX text or URL queries.
        events.insert(DiagnosticEvent(code: code, detail: String(detail.prefix(240))), at: 0)
        events = Array(events.prefix(120))
        try? AppPaths.ensure()
        try? JSONEncoder().encode(events).write(to: eventsURL, options: .atomic)
    }
}

/// flock is automatically released by the OS on process exit/crash. The lock file is never unlinked.
public final class ExecutionLock {
    private var fd: Int32 = -1
    public init(url: URL) throws {
        fd = Darwin.open(url.path, O_CREAT | O_RDWR | O_NOFOLLOW, S_IRUSR | S_IWUSR)
        guard fd >= 0 else { throw LockError.unavailable }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else {
            Darwin.close(fd); fd = -1; throw LockError.busy
        }
    }
    deinit { if fd >= 0 { flock(fd, LOCK_UN); Darwin.close(fd) } }
    public enum LockError: Error { case busy, unavailable }
}

public struct ShortcutRecord: Equatable, Sendable {
    public var name: String
    public var id: String
    public static func parse(_ output: String) -> [ShortcutRecord] {
        output.split(separator: "\n").compactMap { line in
            guard line.last == ")", let split = line.range(of: " (", options: .backwards) else { return nil }
            let id = String(line[split.upperBound..<line.index(before: line.endIndex)])
            guard UUID(uuidString: id) != nil else { return nil }
            return ShortcutRecord(name: String(line[..<split.lowerBound]), id: id)
        }
    }
}
