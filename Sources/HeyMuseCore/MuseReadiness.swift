import Foundation

/// Poll only during an explicit preparation/call request; never a background daemon.
@MainActor public enum MuseReadiness {
    public enum State: Equatable, Sendable {
        case waiting, ready, inCall, connecting, terminated, cancelled, timedOut
    }

    public static func wait(timeout: TimeInterval = 30,
                            pollNanoseconds: UInt64 = 350_000_000,
                            observe: () -> State) async -> State {
        let deadline = ProcessInfo.processInfo.systemUptime + timeout
        while true {
            guard !Task.isCancelled else { return .cancelled }
            let result = observe()
            // An AX read can take time. Never authorize a late press after off/sleep.
            guard !Task.isCancelled else { return .cancelled }
            if result != .waiting { return result }
            guard ProcessInfo.processInfo.systemUptime < deadline else { return .timedOut }
            do { try await Task.sleep(nanoseconds: pollNanoseconds) }
            catch { return .cancelled }
        }
    }
}

/// Prefer explicit loaded/interactive UI evidence. Unknown attributes retain
/// the conservative cold-start fallback; explicit loading never times into ready.
public struct MuseWarmup: Sendable {
    private let startedAt: TimeInterval
    private let minimumDuration: TimeInterval
    private var readySince: TimeInterval?
    private var observedReadySince: TimeInterval?
    public private(set) var usedObservedReadiness = false
    public init(startedAt: TimeInterval, coldStart: Bool) {
        self.startedAt = startedAt
        minimumDuration = coldStart ? 12 : 0
    }
    public mutating func ready(nativeControl: Bool, interface: Bool,
                               documentLoaded: Bool? = nil, composer: Bool? = nil,
                               busy: Bool = false, now: TimeInterval) -> Bool {
        guard nativeControl && interface && !busy && documentLoaded != false && composer != false else {
            readySince = nil; observedReadySince = nil; return false
        }
        if readySince == nil { readySince = now }
        if documentLoaded == true && composer == true {
            if observedReadySince == nil { observedReadySince = now }
            if now - observedReadySince! >= 1 { usedObservedReadiness = true; return true }
        } else { observedReadySince = nil }
        return now - startedAt >= minimumDuration && now - readySince! >= 2
    }
}
