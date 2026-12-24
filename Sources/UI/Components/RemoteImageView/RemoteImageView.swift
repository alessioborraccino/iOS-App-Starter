import Core
import SwiftUI

/// The parent supplies the image bounds so loading never changes the layout.
public struct RemoteImageView<ImageModifier: ViewModifier>: View {
    @Environment(\.accessibilityReduceMotion) private var shouldReduceMotion
    @State private var phase: AsyncImagePhase = .empty
    private let urls: [URL]
    private let placeholderInset: CGFloat
    private let imageModifier: ImageModifier
    @Injected(\.imageCache) private var imageCache: any ImageCacheService

    public init(
        url: URL?,
        fallbackURL: URL? = nil,
        placeholderInset: CGFloat = 0,
        imageModifier: ImageModifier = EmptyModifier()
    ) {
        self.urls = [url, fallbackURL == url ? nil : fallbackURL].compactMap { $0 }
        self.placeholderInset = placeholderInset
        self.imageModifier = imageModifier
    }

    public var body: some View {
        Color.clear
            .overlay { content(for: phase) }
            .task(id: urls) { await loadImage() }
            .accessibilityHidden(true)
    }

    @ViewBuilder
    func content(for phase: AsyncImagePhase) -> some View {
        if let image = phase.image {
            image.resizable().scaledToFit().modifier(imageModifier).transition(.opacity)
        } else if !urls.isEmpty && phase.error == nil {
            ShimmerPlaceholder().padding(placeholderInset).transition(.opacity)
        } else {
            Image(systemName: "photo").foregroundStyle(ColorPalette().secondaryText)
        }
    }

    private func loadImage() async {
        phase = .empty
        do {
            guard let result = try await fetchImage() else { return }
            withTransaction(Self.transaction(wasCached: result.wasCached, shouldReduceMotion: shouldReduceMotion)) {
                phase = .success(result.image)
            }
        } catch {
            guard !Task.isCancelled else { return }
            phase = .failure(error)
        }
    }

    func fetchImage() async throws -> (image: Image, wasCached: Bool)? {
        for url in urls {
            do {
                let result = try await imageCache.data(for: url)
                try Task.checkCancellation()
                guard let image = UIImage(data: result.data) else { throw URLError(.cannotDecodeContentData) }
                return (Image(uiImage: image), result.wasCached)
            } catch {
                try Task.checkCancellation()
                if url == urls.last { throw error }
            }
        }
        return nil
    }

    static func transaction(wasCached: Bool, shouldReduceMotion: Bool) -> Transaction {
        let shouldAnimate = !wasCached && !shouldReduceMotion
        var transaction = Transaction(animation: shouldAnimate ? .easeOut(duration: 0.25) : nil)
        transaction.disablesAnimations = !shouldAnimate
        return transaction
    }
}
