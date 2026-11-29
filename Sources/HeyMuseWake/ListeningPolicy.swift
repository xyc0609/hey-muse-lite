import Foundation

public struct ListeningPolicy: Sendable {
    public var saverEnabled = false
    public var stopThreshold = 20
    public var resumeThreshold = 40
    public var restoreOnAC = true
    public private(set) var batteryAllowsListening = true
    public init() {}
    public var valid: Bool { (1...99).contains(stopThreshold) && (2...100).contains(resumeThreshold) && stopThreshold < resumeThreshold }
    public mutating func update(percent: Int?, onAC: Bool?) {
        guard saverEnabled, valid else { batteryAllowsListening = true; return }
        if restoreOnAC && onAC == true { batteryAllowsListening = true; return }
        // No battery on Mac mini/Studio: leave the prior policy intact.
        guard let percent, (0...100).contains(percent) else { return }
        if percent <= stopThreshold { batteryAllowsListening = false }
        else if percent >= resumeThreshold { batteryAllowsListening = true }
    }
}
