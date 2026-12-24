import SnapshotTesting
import SwiftUI

/// Renders a view offscreen without requiring an application scene.
@MainActor
public func mount<Content: View>(_ host: UIHostingController<Content>) {
    host.safeAreaRegions = []
    host.view.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
    render(host)
}

/// Flushes SwiftUI changes after updating the root view or receiving asynchronous content.
@MainActor
public func render<Content: View>(_ host: UIHostingController<Content>) {
    let strategy = Snapshotting<UIViewController, UIImage>.image(size: host.view.bounds.size)
    strategy.snapshot(host).run { _ in }
}

@MainActor
public func measuredSize<Content: View>(of view: Content) -> CGSize {
    let host = UIHostingController(rootView: view)
    mount(host)
    return host.sizeThatFits(in: host.view.bounds.size)
}
