import Foundation

/// Reparameterizes the accepted path, without changing any mesh geometry.
public enum GenieTimingProfile: Sendable {
    case standard, gentleFast

    public func value(_ progress: Double) -> Double {
        let t = min(1,max(0,progress))
        guard self == .gentleFast else { return t }
        // Symmetric, strictly monotone clock. Endpoint slope is 0.8, middle
        // slope is 1.1: at 0.40 s the endpoints retain the 0.50 s clock speed,
        // while the middle absorbs more of the time saving. Do not restart
        // easing on a partial reversal; evaluate the same canonical progress.
        return t + 0.2*t*(1-t)*(2*t-1)
    }
}
