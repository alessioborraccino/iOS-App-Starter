#if os(macOS)
    import CryptoKit
    import Foundation

    func workspace(_ command: String, _ arguments: ArgumentList) throws {
        var args = arguments
        let bundle = command == "create" ? try args.option("--bundle-id") : nil
        let shouldSkipRoute = command == "add-feature" && args.hasFlag("--no-route")
        let isSubmission = command == "export" && (args.hasFlag("--submission") || args.hasFlag("--minimal"))
        let style = command == "export" ? "full" : try args.option("--style") ?? "full"
        try require(["full", "medium", "simple"].contains(style) || (command == "add-feature" && style == "detail"), "Invalid style.")
        let values = try args.positional(2)
        if command == "create" {
            let app = try identifier(values[0])
            let id = bundle ?? "org.example." + app
            try require(id.wholeMatch(of: /[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+/) != nil, "Invalid bundle identifier.")
            try require(!["modules", "swiftui"].contains(app.lowercased()), "App name conflicts with the generated layout.")
            let root = URL(fileURLWithPath: values[1]).standardizedFileURL
            try require(!root.exists, "Destination exists: \(root.path)")
            try root.folder.makeDirectory()
            try root.folder.canonical.temporary { stage in
                try create(stage, app: app, bundle: id)
                try Feature(root: stage, app: app, name: "Home", style: style).generate()
                try files.moveItem(at: stage, to: root)
            }
            print(root.path)
        } else {
            let root = URL(fileURLWithPath: values[0]).canonical
            let app = try identifier(Plan.file(in: root.child("Modules")).deletingPathExtension().lastPathComponent)
            if command == "export" {
                let output = URL(fileURLWithPath: values[1]).standardizedFileURL
                try Submission(root: root, app: app, isSubmission: isSubmission).export(to: output)
                print(output.path)
            } else {
                try Feature(root: root, app: app, name: identifier(values[1]), style: style).generate(shouldSkipRoute: shouldSkipRoute)
                print(root.path)
            }
        }
    }

    // Xcode configuration IDs remain stable across regenerations (UUID v5, DNS namespace).
    func configurationID(_ bundle: String) -> UUID {
        var namespace = UUID(uuidString: "6ba7b810-9dad-11d1-80b4-00c04fd430c8")!.uuid
        let input = withUnsafeBytes(of: &namespace) { Data($0) } + Data(bundle.utf8)
        var bytes = Array(Insecure.SHA1.hash(data: input).prefix(16))
        bytes[6] = (bytes[6] & 15) | 80
        bytes[8] = (bytes[8] & 63) | 128
        return bytes.withUnsafeBytes { UUID(uuid: $0.loadUnaligned(as: uuid_t.self)) }
    }

    func quoted(_ path: String) -> String {
        "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    func create(_ root: URL, app: String, bundle: String) throws {
        let schemes = "Modules/.swiftpm/xcode/xcshareddata/xcschemes"
        let paths = [
            "AGENTS.md.in": "AGENTS.md", "PrivacyInfo.xcprivacy": "\(app)/PrivacyInfo.xcprivacy",
            "Launch.plist": "Configuration/Launch.plist", "verify": "Scripts/verify", "App.swift.in": "\(app)/\(app)App.swift",
            "project.xcproj": "\(app).xcodeproj/project.xcproj",
            "contents.xcworkspacedata": "\(app).xcworkspace/contents.xcworkspacedata",
            "Package.swift.in": "Modules/Package.swift", "RootView.swift.in": "Modules/Sources/\(app)Navigation/RootView.swift",
            "App.xcscheme": "\(schemes)/\(app).xcscheme", "AppModules-Package.xcscheme": "\(schemes)/\(app)Modules-Package.xcscheme",
        ]
        let location = starter.relative(to: root.canonical)
        let relative = "../" + location
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~/"))
        guard let link = location.addingPercentEncoding(withAllowedCharacters: allowed) else { throw Failure("Invalid Starter path.") }
        for (template, path) in paths {
            let text = try assets.child(template).read()
                .replacingOccurrences(of: "__APP__", with: app)
                .replacingOccurrences(of: "__BUNDLE__", with: bundle)
                .replacingOccurrences(of: "__SKILLS__", with: link + "/Skills")
                .replacingOccurrences(of: "__UI_DOC__", with: link + "/Sources/UI/README.md")
                .replacingOccurrences(of: "__STARTER_DIR__", with: quoted(location))
                .replacingOccurrences(of: "__RELEASE__", with: quoted(location + "/Scripts/verify-release"))
                .replacingOccurrences(of: "__AUDIT__", with: quoted(location + "/Skills/ios-starter-audit/scripts/audit"))
                .replacingOccurrences(of: "__STARTER__", with: String(reflecting: relative))
            try root.child(path).write(text)
        }
        try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: root.child("Scripts/verify").path)
        let configuration: Object = ["id": configurationID(bundle).uuidString, "name": "Default", "options": Object()]
        try root.child("Modules/\(app).xctestplan").writeJSON(["configurations": [configuration], "version": 1, "defaultOptions": Object(), "testTargets": [Object]()])
        try root.child("CLAUDE.md").write("@AGENTS.md\n")
        try launchAssets(root.child(app))
        try root.child(".gitignore").write(".build/\nxcuserdata/\n.DS_Store\n")
        try starter.child(".swift-format").copy(to: root.child(".swift-format"))
    }

    func launchAssets(_ folder: URL) throws {
        let icon = folder.child("AppIcon.icon")
        try assets.child("AppIcon.icon").copy(to: icon)
        let catalog = folder.child("Assets.xcassets")
        let info: Object = ["author": "xcode", "version": 1]
        try catalog.child("Contents.json").writeJSON(["info": info])
        try catalog.child("AccentColor.colorset/Contents.json").writeJSON(["info": info, "colors": [["idiom": "universal"]]])
        let images = catalog.child("LaunchMark.imageset")
        let mark = try XMLElement(xmlString: #"<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 1024 1024"/>"#)
        guard let groups = try icon.child("icon.json").json()["groups"] as? [Object] else { throw Failure("Missing icon groups.") }
        // Icon Composer lists foreground layers first. SVG draws them last.
        for group in groups.reversed() {
            guard let layers = group["layers"] as? [Object] else { throw Failure("Missing icon layers.") }
            for layer in layers.reversed() {
                guard let name = layer["image-name"] as? String,
                    let artwork = try XMLDocument(contentsOf: icon.child("Assets/" + name)).rootElement()
                else { throw Failure("Invalid icon layer.") }
                for node in artwork.children ?? [] {
                    node.detach()
                    mark.addChild(node)
                }
            }
        }
        try images.child("LaunchMark.svg").write(mark.xmlString + "\n")
        try images.child("Contents.json").writeJSON(["info": info, "images": [["idiom": "universal", "filename": "LaunchMark.svg"]], "properties": ["preserves-vector-representation": true]])
        func background(_ red: String, _ green: String, _ blue: String) -> Object {
            let components = ["red": red, "green": green, "blue": blue, "alpha": "1.000"]
            return ["idiom": "universal", "color": ["color-space": "srgb", "components": components] as Object]
        }
        let light = background("0.950", "0.965", "1.000")
        var dark = background("0.045", "0.075", "0.160")
        dark["appearances"] = [["appearance": "luminosity", "value": "dark"]]
        try catalog.child("LaunchBackground.colorset/Contents.json").writeJSON(["info": info, "colors": [light, dark]])
    }
#endif
