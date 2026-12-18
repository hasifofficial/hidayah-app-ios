//
//  FeatureFlagResponse.swift
//  hidayah-app
//

import Foundation

/// The feature flags as the Experiments Portal serves them:
///
///     {
///       "flags": [
///         { "key": "isQuranEnabled", "type": "bool", "value": true },
///         { "key": "isQadaFastingEnabled", "type": "bool", "value": true,
///           "minVersion": { "ios": "2.0" },
///           "platforms": { "android": { "value": false } } }
///       ]
///     }
///
/// The portal leaves out `platforms` when the app sends its platform, since
/// the values are already this platform's. Fields the app doesn't know are
/// ignored. `FeatureFlagConfig` checks it and keeps the flags that apply here.
struct FeatureFlagResponse: Codable, Equatable, Sendable {
    let flags: [Flag]

    struct Flag: Codable, Equatable, Sendable {
        let key: String
        /// bool, int, double, string or json.
        let type: String
        let value: JSONValue
        /// The oldest app version, per platform, the flag applies to.
        var minVersion: [String: String]? = nil
        /// Per-platform values that replace `value`.
        var platforms: [String: PlatformOverride]? = nil
    }

    struct PlatformOverride: Codable, Equatable, Sendable {
        let value: JSONValue
    }
}

/// Any JSON value, for flags of type `json` and for reading a flag's
/// `value` before its type is checked.
enum JSONValue: Codable, Equatable, Sendable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else {
            self = .object(try container.decode([String: JSONValue].self))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()

        switch self {
        case .null:
            try container.encodeNil()
        case .bool(let value):
            try container.encode(value)
        case .number(let value):
            try container.encode(value)
        case .string(let value):
            try container.encode(value)
        case .array(let value):
            try container.encode(value)
        case .object(let value):
            try container.encode(value)
        }
    }
}
