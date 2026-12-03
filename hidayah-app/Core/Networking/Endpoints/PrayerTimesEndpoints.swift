//
//  PrayerTimesEndpoints.swift
//  hidayah-app
//

import Foundation

enum PrayerTimesEndpoints {
    case getCalendar(PrayerTimesQuery)
}

extension PrayerTimesEndpoints: Endpoint {
    var host: String {
        return "api.aladhan.com"
    }

    var path: String {
        switch self {
        case .getCalendar(let query):
            return "/v1/calendar/from/\(query.fromDate)/to/\(query.toDate)"
        }
    }

    var queryItems: [URLQueryItem]? {
        switch self {
        case .getCalendar(let query):
            return query.queryItems
        }
    }

    var method: RequestMethod {
        switch self {
        case .getCalendar:
            return .get
        }
    }

    var header: [String: String]? {
        switch self {
        case .getCalendar:
            return ["Accept": "application/json"]
        }
    }

    var body: [String: String]? {
        switch self {
        case .getCalendar:
            return nil
        }
    }

    var timeoutInterval: TimeInterval {
        switch self {
        case .getCalendar:
            return 20
        }
    }
}
