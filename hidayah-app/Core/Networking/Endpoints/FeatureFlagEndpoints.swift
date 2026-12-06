//
//  FeatureFlagEndpoints.swift
//  hidayah-app
//

import Foundation

enum FeatureFlagEndpoints {
    case getFeatureFlags
}

extension FeatureFlagEndpoints: Endpoint {
    var host: String {
        return "hidayah.hasifofficial.com"
    }

    /// Debug builds read the staging file, so flags can be tried there
    /// first; Release builds (TestFlight and the App Store) read the live one.
    var path: String {
        switch self {
        case .getFeatureFlags:
            #if DEBUG
            return "/experiments/staging/config.json"
            #else
            return "/experiments/config.json"
            #endif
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

    /// Always asks the server, so a change in the file is picked up on the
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
