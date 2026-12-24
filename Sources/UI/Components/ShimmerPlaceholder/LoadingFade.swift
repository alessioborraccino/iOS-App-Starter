import SwiftUI

extension View {
    /// Animate only the transition from a placeholder to loaded content.
    public func loadingFade(isLoaded: Bool) -> some View {
        modifier(LoadingFade(isLoaded: isLoaded))
    }
}

private struct LoadingFade: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var shouldReduceMotion
    let isLoaded: Bool

    func body(content: Content) -> some View {
        content.animation(isLoaded && !shouldReduceMotion ? .easeOut(duration: 0.25) : nil, value: isLoaded)
    }
}
