import SwiftUI

extension View {
    func withPokeballReveal() -> some View {
        modifier(PokeballReveal())
    }
}

private struct PokeballReveal: ViewModifier {

    @Environment(\.accessibilityReduceMotion)
    private var shouldReduceMotion

    @State private var isVisible = true
    @State private var hasSwept = false
    @State private var isOpen = false

    private let navy = Color("LaunchBackground", bundle: .main)

    func body(content: Content) -> some View {
        content
            .blur(radius: isOpen || shouldReduceMotion ? 0 : 6)
            .opacity(isOpen || shouldReduceMotion ? 1 : 0.85)
            .animation(.easeOut(duration: 0.4), value: isOpen)
            .allowsHitTesting(!isVisible)
            .accessibilityHidden(isVisible)
            .overlay {
                if isVisible {
                    GeometryReader { proxy in
                        ZStack {
                            panel(isTop: false, height: proxy.size.height)
                            panel(isTop: true, height: proxy.size.height)

                            if !shouldReduceMotion && !isOpen {
                                shine
                                    .transition(.identity)
                            }
                        }
                        .opacity(shouldReduceMotion && isOpen ? 0 : 1)
                    }
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                    .transition(.identity)
                }
            }
            .onAppear {
                guard isVisible, !hasSwept, !isOpen else { return }

                if shouldReduceMotion {
                    reveal()
                    return
                }

                withAnimation(.linear(duration: 0.55)) {
                    hasSwept = true
                } completion: {
                    reveal()
                }
            }
    }

    private var shine: some View {
        LinearGradient(
            colors: [
                .white.opacity(0),
                .white.opacity(0.45),
                .white.opacity(0.95),
                .white.opacity(0.45),
                .white.opacity(0),
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(width: 92, height: 260)
        .rotationEffect(.degrees(22))
        .offset(x: hasSwept ? 150 : -150)
        .frame(width: 168, height: 180)
        .clipShape(Ellipse())
    }

    private func reveal() {
        withAnimation(
            shouldReduceMotion
                ? .easeOut(duration: 0.2)
                : .timingCurve(0.55, 0, 0.25, 1, duration: 0.4)
        ) {
            isOpen = true
        } completion: {
            isVisible = false
        }
    }

    private func panel(isTop: Bool, height: CGFloat) -> some View {
        let buttonDiameter: CGFloat = 54
        let travel = (height + buttonDiameter) / 2

        return
            navy
            .overlay {
                Image("LaunchMark", bundle: .main)
                    .overlay {
                        if !isTop {
                            Circle()
                                .fill(navy)
                                .frame(
                                    width: buttonDiameter,
                                    height: buttonDiameter
                                )
                        }
                    }
            }
            .mask {
                ZStack {
                    Rectangle()
                        .frame(height: height / 2 + 1)
                        .frame(
                            maxHeight: .infinity,
                            alignment: isTop ? .top : .bottom
                        )

                    if isTop {
                        Circle()
                            .frame(
                                width: buttonDiameter,
                                height: buttonDiameter
                            )
                    }
                }
            }
            .offset(
                y: isOpen && !shouldReduceMotion
                    ? (isTop ? -travel : travel)
                    : 0
            )
    }
}
