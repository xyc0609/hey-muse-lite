import Foundation

/// A transient idle/missing-input reading must never reopen our microphone in
/// a Muse call. Require a continuous known-idle interval after observed activity.
public struct CallActivityGate: Sendable {
    private var active = false
    private var idleSince: TimeInterval?
    public init() {}
    public mutating func allowsListening(busy: Bool?, now: TimeInterval) -> Bool {
        guard let busy else { idleSince = nil; return false }
        if busy { active = true; idleSince = nil; return false }
        guard active else { return true }
        if idleSince == nil { idleSince = now }
        guard now - idleSince! >= 3 else { return false }
        active = false; idleSince = nil; return true
    }
}
