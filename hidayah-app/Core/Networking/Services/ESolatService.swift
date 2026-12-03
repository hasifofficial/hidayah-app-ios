//
//  ESolatService.swift
//  hidayah-app
//

import Foundation

protocol ESolatServiceable: Sendable {
    /// Dates are "2026-12-01". e-Solat answers within one year only.
    func getPrayerTimes(zone: String, startDate: String, endDate: String) async throws -> ESolatResponse
}

final class ESolatService: ESolatServiceable {
    private let apiClientService: APIClientService

    init(
        apiClientService: APIClientService
    ) {
        self.apiClientService = apiClientService
    }

    func getPrayerTimes(zone: String, startDate: String, endDate: String) async throws -> ESolatResponse {
        try await apiClientService.request(
            endpoint: ESolatEndpoints.getPrayerTimes(
                zone: zone,
                startDate: startDate,
                endDate: endDate
            ),
            type: ESolatResponse.self
        )
    }
}

/// Never downloads anything: used while unit tests run.
struct OfflineESolatService: ESolatServiceable {
    func getPrayerTimes(zone: String, startDate: String, endDate: String) async throws -> ESolatResponse {
        throw RequestError.noResponse
    }
}
