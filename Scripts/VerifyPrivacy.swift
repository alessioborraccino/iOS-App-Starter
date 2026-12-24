import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

func manifest(_ path: URL) throws -> NSDictionary {
    let data = try Data(contentsOf: path)
    guard let value = try PropertyListSerialization.propertyList(from: data, format: nil) as? NSDictionary else {
        fail("Invalid privacy manifest at \(path.path)")
    }
    return value
}

func check(_ path: URL, category: String, reason: String) throws {
    let entries = try manifest(path)["NSPrivacyAccessedAPITypes"] as? [[String: Any]] ?? []
    let declared = entries.contains { entry in
        entry["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategory" + category
            && (entry["NSPrivacyAccessedAPITypeReasons"] as? [String])?.contains(reason) == true
    }
    if !declared { fail("\(path.path) lacks \(category) reason \(reason)") }
}

func verify() throws {
    let args = CommandLine.arguments
    guard args.count >= 3 else { fail("Expected app path, source manifest and optional Category=Reason pairs.") }
    let product = URL(fileURLWithPath: args[1])
    let source = URL(fileURLWithPath: args[2])
    let archived = product.appendingPathComponent("PrivacyInfo.xcprivacy")
    guard try manifest(archived) == manifest(source) else { fail("Archived app privacy manifest differs from source.") }
    for argument in args.dropFirst(3) {
        let parts = argument.components(separatedBy: "=")
        guard parts.count == 2 else { fail("Expected Category=Reason, got \(argument)") }
        try check(archived, category: parts[0], reason: parts[1])
    }
    let children = try FileManager.default.contentsOfDirectory(at: product, includingPropertiesForKeys: nil)
    for (module, category, reason) in [("Core", "UserDefaults", "CA92.1"), ("UI", "FileTimestamp", "C617.1")] {
        let bundles = children.filter { $0.lastPathComponent.hasSuffix("_\(module).bundle") }
        guard bundles.count == 1, let bundle = bundles.first else { fail("Expected one Starter \(module) resource bundle.") }
        try check(bundle.appendingPathComponent("PrivacyInfo.xcprivacy"), category: category, reason: reason)
    }
    print("Verified app, Core and UI privacy manifests in \(product.lastPathComponent)")
}

do { try verify() } catch { fail(String(describing: error)) }
