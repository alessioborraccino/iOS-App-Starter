import SwiftUI
import UIKit

public struct ThemeModifier: ViewModifier {
    private let theme: Theme

    public init(theme: Theme) {
        self.theme = theme
    }

    public func body(content: Content) -> some View {
        content
            .background { ThemeTransition().allowsHitTesting(false) }
            .preferredColorScheme(theme.scheme)
    }
}

private struct ThemeTransition: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: UIView, previous) in
            guard previous.userInterfaceStyle != .unspecified else { return }
            WindowCrossfade.begin(in: view.window, configure: ThemeTransitionExclusion.mask)
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}

extension View {
    public func observingTheme(_ theme: Theme) -> some View {
        modifier(ThemeModifier(theme: theme))
    }

    /// Keeps a capsule-shaped control visible while the previous window appearance fades out.
    public func excludeCapsuleFromThemeTransition() -> some View {
        background { ThemeTransitionExclusion().allowsHitTesting(false) }
    }
}

private struct ThemeTransitionExclusion: UIViewRepresentable {
    @MainActor private static let markers = NSHashTable<UIView>.weakObjects()

    func makeUIView(context: Context) -> UIView {
        let marker = UIView()
        Self.markers.add(marker)
        return marker
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    @MainActor static func mask(_ snapshot: UIView, in window: UIWindow) {
        let activeMarkers = markers.allObjects.filter { $0.window === window }
        guard !activeMarkers.isEmpty else { return }

        let path = UIBezierPath(rect: snapshot.bounds)
        for marker in activeMarkers {
            let frame = marker.convert(marker.bounds, to: window)
            guard frame.intersects(window.bounds) else { continue }
            path.append(UIBezierPath(roundedRect: frame, cornerRadius: frame.height / 2).reversing())
        }
        let mask = CAShapeLayer()
        mask.frame = snapshot.bounds
        mask.path = path.cgPath
        snapshot.layer.mask = mask
    }
}
