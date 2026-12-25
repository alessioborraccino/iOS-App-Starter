import SwiftUI
import UIKit

public struct LanguageModifier: ViewModifier {
    @Environment(\.locale) private var inheritedLocale
    private let locale: Locale?

    public init(locale: Locale?) {
        self.locale = locale
    }

    public func body(content: Content) -> some View {
        let resolved = locale ?? inheritedLocale
        content
            .environment(\.locale, resolved)
            .background { LanguageTransition(locale: resolved).allowsHitTesting(false) }
    }
}

private struct LanguageTransition: UIViewRepresentable {
    let locale: Locale

    final class Coordinator {
        var locale: Locale

        init(locale: Locale) { self.locale = locale }
    }

    func makeCoordinator() -> Coordinator { Coordinator(locale: locale) }

    func makeUIView(context: Context) -> UIView { UIView() }

    func updateUIView(_ view: UIView, context: Context) {
        guard context.coordinator.locale != locale else { return }
        context.coordinator.locale = locale
        WindowCrossfade.begin(in: view.window)
    }
}

extension View {
    public func observingLanguage(_ locale: Locale?) -> some View {
        modifier(LanguageModifier(locale: locale))
    }

    /// Resolves the title again when the language changes while the screen is visible.
    public func localizedNavigationTitle(_ title: LocalizedStringResource) -> some View {
        modifier(LocalizedNavigationTitle(title: title))
    }
}

private struct LocalizedNavigationTitle: ViewModifier {
    @Environment(\.locale) private var locale
    let title: LocalizedStringResource

    func body(content: Content) -> some View {
        var resource = title
        resource.locale = locale
        return content.navigationTitle(Text(verbatim: String(localized: resource)))
    }
}
