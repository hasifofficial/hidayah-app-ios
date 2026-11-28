//
//  FeatureFlagConfig.swift
//  hidayah-app
//

import Foundation

/// A flag's value, already checked against the type the file declares.
enum FeatureFlagValue: Equatable, Sendable {
    case bool(Bool)
    case int(Int)
    case double(Double)
    case string(String)
    case json(JSONValue)
}

/// The flags from a `FeatureFlagResponse` that apply to this app on iOS.
///
/// A flag is left out, so the app's built-in default applies, when its type
/// is unknown, its value doesn't match its type, or this app is older than
/// its `minVersion.ios`. A file with a newer schema or a repeated key is
/// rejected whole, so the last good copy stays in use.
struct FeatureFlagConfig: Equatable, Sendable {
    /// The newest `schemaVersion` this app understands.
    static let supportedSchemaVersion = 1

    let updatedAt: String?
    let flags: [String: FeatureFlagValue]

    enum ResolveFailure: Error, Equatable {
        case unsupportedSchema(Int)
        case duplicateKey(String)
    }

    /// Checks `response`, keeping the flags that apply to `appVersion`
    /// (such as "2.0") on iOS.
    static func resolve(_ response: FeatureFlagResponse, appVersion: String) throws -> FeatureFlagConfig {
        guard response.schemaVersion <= supportedSchemaVersion else {
            throw ResolveFailure.unsupportedSchema(response.schemaVersion)
        }

        var flags: [String: FeatureFlagValue] = [:]
        var seenKeys: Set<String> = []

        for flag in response.flags {
            guard seenKeys.insert(flag.key).inserted else {
                throw ResolveFailure.duplicateKey(flag.key)
            }

            if let minVersion = flag.minVersion?[platform],
               AppVersion.compare(appVersion, minVersion) == .orderedAscending {
                continue
            }

            let raw = flag.platforms?[platform]?.value ?? flag.value
            if let value = typedValue(raw, type: flag.type) {
                flags[flag.key] = value
            }
        }

        return FeatureFlagConfig(updatedAt: response.updatedAt, flags: flags)
    }

    private static let platform = "ios"

    private static func typedValue(_ raw: JSONValue, type: String) -> FeatureFlagValue? {
        switch (type, raw) {
        case ("bool", .bool(let value)):
            return .bool(value)
        case ("int", .number(let value)):
            guard let int = Int(exactly: value) else { return nil }
            return .int(int)
        case ("double", .number(let value)):
            return .double(value)
        case ("string", .string(let value)):
            return .string(value)
        case ("json", _):
            return .json(raw)
        default:
            return nil
        }
    }
}

/// Dotted version numbers such as "2.0" or "2.1.3".
enum AppVersion {
    /// Compares part by part, so "2.10" is newer than "2.9" and "2" equals
    /// "2.0". Parts that aren't numbers count as 0.
    static func compare(_ lhs: String, _ rhs: String) -> ComparisonResult {
        let left = parts(lhs)
        let right = parts(rhs)

        for index in 0..<max(left.count, right.count) {
            let l = index < left.count ? left[index] : 0
            let r = index < right.count ? right[index] : 0
            if l != r {
                return l < r ? .orderedAscending : .orderedDescending
            }
        }
        return .orderedSame
    }

    /// This build's `CFBundleShortVersionString`.
    static var current: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    private static func parts(_ version: String) -> [Int] {
        version.split(separator: ".").map { Int($0) ?? 0 }
    }
}
