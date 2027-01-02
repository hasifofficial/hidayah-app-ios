//
//  HostedTimetableService.swift
//  hidayah-app
//

import Foundation

/// A timetable the app's server keeps.
enum HostedTimetable: Equatable, Sendable {
    case singapore
    /// A `KemenagCity` id.
    case indonesia(city: String)

    func endpoint(year: Int) -> HostedTimetableEndpoints {
        switch self {
        case .singapore: return .singapore(year: year)
        case .indonesia(let city): return .indonesia(city: city, year: year)
        }
    }
}

protocol HostedTimetableServiceable: Sendable {
    /// Throws when the year isn't up yet (the server answers 404).
    func getTimetable(_ timetable: HostedTimetable, year: Int) async throws -> HostedTimetableResponse
    func getJakimZones() async throws -> JakimZoneList
}

final class HostedTimetableService: HostedTimetableServiceable {
    private let apiClientService: APIClientService

    init(
        apiClientService: APIClientService
    ) {
        self.apiClientService = apiClientService
    }

    func getTimetable(_ timetable: HostedTimetable, year: Int) async throws -> HostedTimetableResponse {
        try await apiClientService.request(
            endpoint: timetable.endpoint(year: year),
            type: HostedTimetableResponse.self
        )
    }

    func getJakimZones() async throws -> JakimZoneList {
        try await apiClientService.request(
            endpoint: HostedTimetableEndpoints.jakimZones,
            type: JakimZoneList.self
        )
    }
}

/// Never downloads anything: used while unit tests run.
struct OfflineHostedTimetableService: HostedTimetableServiceable {
    func getTimetable(_ timetable: HostedTimetable, year: Int) async throws -> HostedTimetableResponse {
        throw RequestError.noResponse
    }

    func getJakimZones() async throws -> JakimZoneList {
        throw RequestError.noResponse
    }
}
