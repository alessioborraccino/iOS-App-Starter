import UIKit

@MainActor enum WindowCrossfade {
    static func begin(in window: UIWindow?, configure: ((UIView, UIWindow) -> Void)? = nil) {
        guard !UIAccessibility.isReduceMotionEnabled,
            let window,
            window.windowScene?.activationState == .foregroundActive,
            let snapshot = window.snapshotView(afterScreenUpdates: false)
        else { return }

        // Keep the last rendered frame visible while the new appearance draws underneath.
        snapshot.isUserInteractionEnabled = false
        snapshot.accessibilityElementsHidden = true
        configure?(snapshot, window)
        window.addSubview(snapshot)
        UIView.animate(withDuration: 0.35, delay: 0, options: [.curveEaseInOut, .allowUserInteraction]) {
            snapshot.alpha = 0
        } completion: { _ in
            snapshot.removeFromSuperview()
        }
    }
}
