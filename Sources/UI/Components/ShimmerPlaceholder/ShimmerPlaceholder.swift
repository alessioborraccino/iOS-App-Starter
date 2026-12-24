import SwiftUI

/// A loading surface that takes its size from the surrounding layout.
public struct ShimmerPlaceholder: View {
    @Environment(\.accessibilityReduceMotion) private var shouldReduceMotion
    @Environment(\.colorScheme) private var scheme

    public init() {}

    public var body: some View {
        Color.primary.opacity(scheme == .light ? 0.11 : 0.08)
            .overlay {
                if !shouldReduceMotion {
                    GeometryReader { proxy in
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.18),
                                .init(color: .white.opacity(scheme == .light ? 0.65 : 0.13), location: 0.5),
                                .init(color: .clear, location: 0.82),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .scaleEffect(2)
                        .phaseAnimator([false, true]) { band, end in
                            band.offset(
                                x: end ? proxy.size.width * 1.2 : -proxy.size.width * 1.2,
                                y: end ? proxy.size.height * 1.2 : -proxy.size.height * 1.2
                            )
                        } animation: { end in
                            end ? .linear(duration: 1.5) : nil
                        }
                    }
                }
            }
            .clipShape(.rect(cornerRadius: CornerRadius.large))
            .accessibilityHidden(true)
    }
}
