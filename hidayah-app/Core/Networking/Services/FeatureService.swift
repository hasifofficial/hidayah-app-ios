//
//  FeatureService.swift
//  hidayah-app
//

import Foundation

protocol FeatureServiceable: Sendable {
    func getFeatureFlags() async throws -> FeatureFlagResponse
}

final class FeatureService: FeatureServiceable {
    private let apiClientService: APIClientService
    private let appVersion: String
    private let osVersion: String
    private let deviceID: String?

    init(
        apiClientService: APIClientService,
        appVersion: String = AppVersion.current,
        osVersion: String = AppVersion.currentOS,
        deviceID: String? = nil
    ) {
        self.apiClientService = apiClientService
        self.appVersion = appVersion
        self.osVersion = osVersion
        self.deviceID = deviceID
    }

    func getFeatureFlags() async throws -> FeatureFlagResponse {
        try await apiClientService.request(
            endpoint: FeatureFlagEndpoints.getFeatureFlags(appVersion: appVersion, osVersion: osVersion, deviceID: deviceID),
            type: FeatureFlagResponse.self
        )
    }
}

/// Never downloads anything: used while unit tests run so the shared
/// feature flags stay on their defaults.
struct OfflineFeatureService: FeatureServiceable {
    func getFeatureFlags() async throws -> FeatureFlagResponse {
        throw RequestError.noResponse
    }
}
