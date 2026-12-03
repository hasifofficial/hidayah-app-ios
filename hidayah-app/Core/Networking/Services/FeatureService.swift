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

    init(
        apiClientService: APIClientService
    ) {
        self.apiClientService = apiClientService
    }

    func getFeatureFlags() async throws -> FeatureFlagResponse {
        try await apiClientService.request(
            endpoint: FeatureFlagEndpoints.getFeatureFlags,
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
