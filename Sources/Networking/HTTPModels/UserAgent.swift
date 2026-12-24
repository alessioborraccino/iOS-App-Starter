import Foundation

struct UserAgent: Equatable, Sendable {
    private let appName: String
    private let appVersion: String
    private let osVersion: String

    init(appName: String, appVersion: String, osVersion: String) {
        self.appName = appName
        self.appVersion = appVersion
        self.osVersion = osVersion
    }

    init(bundle: Bundle = .main) {
        self.init(
            appName: bundle.bundleIdentifier ?? "App",
            appVersion: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0",
            osVersion: UserAgent.osVersion
        )
    }

    var asURLHeaderValue: String {
        "\(appName)/\(appVersion) iOS/\(osVersion)"
    }
}

extension UserAgent {
    private static var osVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }
}
