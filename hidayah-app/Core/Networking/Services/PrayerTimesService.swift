//
//  PrayerTimesService.swift
//  hidayah-app
//

import Foundation

/// What to ask the prayer times API for.
struct PrayerTimesQuery: Equatable, Sendable {
    /// "30-11-2026".
    let fromDate: String
    let toDate: String
    let basis: Basis

    /// Everything that changes the times themselves. Times saved for
    /// another basis can't be used.
    struct Basis: Codable, Equatable, Sendable {
        let latitude: Double
        let longitude: Double
        let timeZoneID: String
        let methodID: Int?
        let asrMethod: AsrMethod
        let highLatitudeRule: HighLatitudeRule
        /// JAKIM's zone for the place, for official times; nil outside
        /// Malaysia.
        var jakimZone: String? = nil
        /// The `KemenagCity` for the place, for official times; nil outside
        /// Indonesia.
        var kemenagCity: String? = nil
        /// Goes up when the same choices are asked for differently, so times
        /// saved before are downloaded again.
        var revision: Int? = 5
        /// The `JakimZoneList.version` that `jakimZone` is a code from; nil
        /// is 1, or no zone.
        var jakimZoneList: Int? = nil

        /// The authority whose times these are: the one chosen, or with
        /// Automatic, the country's.
        var authority: PrayerAuthority? {
            if let methodID { return PrayerAuthority(methodID: methodID) }
            return PrayerAuthority(timeZoneID: timeZoneID)
        }

        /// Whether these are JAKIM's times, chosen or automatic in Malaysia.
        var usesJAKIM: Bool { authority == .jakim }
    }

    init(basis: Basis, from: Date, days: Int) {
        let timeZone = TimeZone(identifier: basis.timeZoneID) ?? .current
        let calendar = PrayerSchedule.calendar(in: timeZone)
        let last = calendar.date(byAdding: .day, value: days - 1, to: from) ?? from

        self.basis = basis
        fromDate = Self.dateText(from, calendar: calendar)
        toDate = Self.dateText(last, calendar: calendar)
    }

    var queryItems: [URLQueryItem] {
        var items = [
            URLQueryItem(name: "latitude", value: "\(basis.latitude)"),
            URLQueryItem(name: "longitude", value: "\(basis.longitude)"),
            URLQueryItem(name: "timezonestring", value: basis.timeZoneID),
            URLQueryItem(name: "school", value: "\(basis.asrMethod.rawValue)"),
            URLQueryItem(name: "latitudeAdjustmentMethod", value: "\(basis.highLatitudeRule.rawValue)"),
            URLQueryItem(name: "iso8601", value: "true")
        ]
        if basis.usesJAKIM {
            // JAKIM moved Fajr from 20° to 18° in 2019, but Aladhan's JAKIM
            // method still has 20°, about eight minutes too early.
            items.append(URLQueryItem(name: "method", value: "99"))
            items.append(URLQueryItem(name: "methodSettings", value: "18,null,18"))
        } else if let methodID = basis.methodID ?? basis.authority?.methodID {
            // Automatic in Singapore and Indonesia asks for their authority
            // by name, so Aladhan stands in with the same method.
            items.append(URLQueryItem(name: "method", value: "\(methodID)"))
        }
        return items
    }

    private static func dateText(_ date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%02d-%02d-%04d", parts.day ?? 0, parts.month ?? 0, parts.year ?? 0)
    }
}

protocol PrayerTimesServiceable: Sendable {
    func getCalendar(_ query: PrayerTimesQuery) async throws -> PrayerTimesResponse
}

final class PrayerTimesService: PrayerTimesServiceable {
    private let apiClientService: APIClientService

    init(
        apiClientService: APIClientService
    ) {
        self.apiClientService = apiClientService
    }

    func getCalendar(_ query: PrayerTimesQuery) async throws -> PrayerTimesResponse {
        try await apiClientService.request(
            endpoint: PrayerTimesEndpoints.getCalendar(query),
            type: PrayerTimesResponse.self
        )
    }
}

/// Never downloads anything: used while unit tests run so the shared
/// manager stays off the network.
struct OfflinePrayerTimesService: PrayerTimesServiceable {
    func getCalendar(_ query: PrayerTimesQuery) async throws -> PrayerTimesResponse {
        throw RequestError.noResponse
    }
}
