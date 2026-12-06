import Foundation

/// Call/launch failures are retryable; they must not latch capture off.
/// Capture safety faults remain latched even after Muse quits.
public struct ListeningFailures: Sendable {
    public private(set) var capture: String?
    public private(set) var call: String?
    public var blocksListening: Bool { capture != nil || call == "muse_not_installed" }
    public init() {}
    public mutating func recordCapture(_ code: String) { capture = code }
    public mutating func recordCall(_ code: String) { call = code }
    public mutating func clearCall() { call = nil }
    public mutating func reset() { capture = nil; call = nil }
}
