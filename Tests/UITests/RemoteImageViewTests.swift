import Core
import FactoryTesting
import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite(.container) struct RemoteImageViewTests {
    @Test(arguments: [true, false])
    func `given an image URL, when the view appears, then it requests that URL once from the injected cache`(wasCached: Bool) async throws {

        let url = URL(string: "https://example.com/image.png")!
        let image = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4))
            .image { context in
                UIColor.red.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
            }
        let data = try #require(image.pngData())
        let cache = ImageCacheServiceMock()
        cache.dataHandler = { requestedURL in
            #expect(requestedURL == url)
            return ImageCacheResult(data: data, wasCached: wasCached)
        }
        DIContainer.shared.imageCache.register { cache }

        let host = UIHostingController(rootView: RemoteImageView(url: url))
        mount(host)
        defer { withExtendedLifetime(host) {} }
        let deadline = ContinuousClock.now + .seconds(2)
        while cache.dataCallCount == 0 && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(cache.dataCallCount == 1)
    }

    @Test(arguments: [true, false], [true, false])
    func `given cache and motion settings, when revealing an image, then only new images with motion enabled fade`(wasCached: Bool, shouldReduceMotion: Bool) {

        let transaction = RemoteImageView<EmptyModifier>.transaction(wasCached: wasCached, shouldReduceMotion: shouldReduceMotion)
        #expect((transaction.animation != nil) == (!wasCached && !shouldReduceMotion))
        #expect(transaction.disablesAnimations == (wasCached || shouldReduceMotion))
    }

    @Test
    func `given unavailable artwork, when loading fails, then the fallback uses the same cache`() async throws {

        let url = URL(string: "https://example.com/art.png")!
        let fallback = URL(string: "https://example.com/sprite.png")!
        let data = try #require(UIImage(systemName: "photo")?.pngData())
        let cache = ImageCacheServiceMock()
        cache.dataHandler = { requestedURL in
            if requestedURL == url { throw URLError(.badServerResponse) }
            #expect(requestedURL == fallback)
            return ImageCacheResult(data: data, wasCached: true)
        }
        DIContainer.shared.imageCache.register { cache }

        let view = RemoteImageView(url: url, fallbackURL: fallback)
        let result = try await view.fetchImage()
        #expect(result?.wasCached == true)
        #expect(cache.dataCallCount == 2)
    }

    @Test
    func `given a missing URL, when the view appears, then it skips the injected cache`() async {

        let cache = ImageCacheServiceMock()
        cache.dataHandler = { _ in throw URLError(.badURL) }
        DIContainer.shared.imageCache.register { cache }

        let host = UIHostingController(rootView: RemoteImageView(url: nil))
        mount(host)
        defer { withExtendedLifetime(host) {} }
        await Task.yield()
        #expect(cache.dataCallCount == 0)
    }

    @Test
    func `given a wide image, when loaded into a square, then it scales to fit without stretching`() {

        let source = UIGraphicsImageRenderer(size: CGSize(width: 80, height: 40))
            .image { context in
                UIColor.red.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 80, height: 40))
            }
        let view = RemoteImageView(url: nil).content(for: .success(Image(uiImage: source)))
        let host = UIHostingController(rootView: view)
        #expect(host.sizeThatFits(in: CGSize(width: 64, height: 64)) == CGSize(width: 64, height: 32))
    }

    @Test
    func `given a missing image, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension RemoteImageViewTests {
    var sample: some View {
        RemoteImageView(url: nil).frame(width: 80, height: 80)
    }
}
