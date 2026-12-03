import Foundation

extension TailingDisplayProfile {
    /// Single source of truth for settings and the actual transcode path.
    /// The automatic cap is a fixed policy, not network-adaptive rate control.
    func outputBitrate(for frameRate: ZeehoFrameRate, override: Int?) -> Int {
        override ?? min(24_000_000, Int((Double(frameRate.bitrate) * bitrateScale).rounded()))
    }
}
