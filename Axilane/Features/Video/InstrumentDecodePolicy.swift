import Foundation

/// App activity is published by the main-thread controller; codec workers never read UIKit.
/// Each output session owns a policy on its serial codec queue. A hardware attempt that
/// fails falls back to software for the rest of that output session (no retry oscillation).
final class InstrumentDecodePolicy {
    private static let activityLock = NSLock()
    private static var applicationActive = false
    private var softwareOnly = false
    private var attemptedHardware = false

    static func setApplicationActive(_ active: Bool) {
        activityLock.lock(); defer { activityLock.unlock() }
        applicationActive = active
    }

    func beginDecoderAttempt() -> Bool {
        Self.activityLock.lock()
        let active = Self.applicationActive
        Self.activityLock.unlock()
        attemptedHardware = active && !softwareOnly
        return attemptedHardware
    }

    /// Called before the existing IDR-based decoder recovery. Returns true once when
    /// a hardware-enabled attempt has failed; subsequent decoder builds request software.
    @discardableResult
    func decoderFailed() -> Bool {
        guard attemptedHardware, !softwareOnly else { return false }
        softwareOnly = true
        attemptedHardware = false
        return true
    }
}
