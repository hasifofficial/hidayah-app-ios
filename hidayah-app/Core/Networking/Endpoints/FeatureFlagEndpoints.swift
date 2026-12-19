//
//  FeatureFlagEndpoints.swift
//  hidayah-app
//

import Foundation

/// Hidayah in the Experiments Portal (experiments.hasifofficial.com), which
/// serves the feature flags for each build.
enum ExperimentsPortal {
    static let host = "experiments.hasifofficial.com"

    /// The portal app that Debug builds read, so flags can be tried there first.
    static let stagingClientID = "hx_yf9k4jahyw"

    /// The portal app that Release builds (TestFlight and the App Store) read.
    static let productionClientID = "hx_dvqq9qetqn"

    /// Which portal app this build reads, for Settings > Developer.
    static var environmentName: String {
        #if DEBUG
        return "Staging"
        #else
        return "Production"
        #endif
    }

    /// This build's client ID.
    static var clientID: String {
        #if DEBUG
        return stagingClientID
        #else
        return productionClientID
        #endif
    }

    /// The portal answers 400 to a malformed version, which would cost the
    /// app its flags, so a version is only sent when it is plain numbers such
    /// as "2.3" or "17.4.1".
    static func isSendableVersion(_ version: String) -> Bool {
        version.range(of: #"^\d{1,6}(\.\d{1,6}){0,3}$"#, options: .regularExpression) != nil
    }
}

enum FeatureFlagEndpoints {
    /// The portal picks each flag's value for this platform, app version, OS
    /// version and device (its targeting rules), so the app gets the values
    /// that apply.
    case getFeatureFlags(appVersion: String, osVersion: String, deviceID: String?)
}

extension FeatureFlagEndpoints: Endpoint {
    var host: String {
        return ExperimentsPortal.host
    }

    var path: String {
        switch self {
        case .getFeatureFlags:
            return "/api/v1/clients/\(ExperimentsPortal.clientID)/flags"
        }
    }

    var queryItems: [URLQueryItem]? {
        switch self {
        case .getFeatureFlags(let appVersion, let osVersion, let deviceID):
            var items = [URLQueryItem(name: "platform", value: "ios")]
            if ExperimentsPortal.isSendableVersion(appVersion) {
                items.append(URLQueryItem(name: "app_version", value: appVersion))
            }
            if ExperimentsPortal.isSendableVersion(osVersion) {
                items.append(URLQueryItem(name: "os_version", value: osVersion))
            }
            if let deviceID, !deviceID.isEmpty {
                items.append(URLQueryItem(name: "device_id", value: deviceID))
            }
            return items
        }
    }

    var method: RequestMethod {
        switch self {
        case .getFeatureFlags:
            return .get
        }
    }

    var header: [String: String]? {
        switch self {
        case .getFeatureFlags:
            return ["Accept": "application/json"]
        }
    }

    var body: [String: String]? {
        switch self {
        case .getFeatureFlags:
            return nil
        }
    }

    /// Always asks the server, so a change in the portal is picked up on the
    /// next refresh instead of whenever the HTTP cache expires.
    var cachePolicy: URLRequest.CachePolicy {
        switch self {
        case .getFeatureFlags:
            return .reloadIgnoringLocalCacheData
        }
    }

    /// Short, since What's New waits for the flags on launch.
    var timeoutInterval: TimeInterval {
        switch self {
        case .getFeatureFlags:
            return 10
        }
    }
}
