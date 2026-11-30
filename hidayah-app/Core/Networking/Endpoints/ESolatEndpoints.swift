//
//  ESolatEndpoints.swift
//  hidayah-app
//

import Foundation

enum ESolatEndpoints {
    /// Dates are "2026-12-01", both in the same year.
    case getPrayerTimes(zone: String, startDate: String, endDate: String)
}

extension ESolatEndpoints: Endpoint {
    var host: String {
        return "www.e-solat.gov.my"
    }

    var path: String {
        switch self {
        case .getPrayerTimes:
            return "/index.php"
        }
    }

    var queryItems: [URLQueryItem]? {
        switch self {
        case .getPrayerTimes(let zone, _, _):
            return [
                URLQueryItem(name: "r", value: "esolatApi/takwimsolat"),
                URLQueryItem(name: "period", value: "duration"),
                URLQueryItem(name: "zone", value: zone)
            ]
        }
    }

    var method: RequestMethod {
        switch self {
        case .getPrayerTimes:
            return .post
        }
    }

    var header: [String: String]? {
        switch self {
        case .getPrayerTimes:
            return ["Accept": "application/json"]
        }
    }

    var body: [String: String]? {
        switch self {
        case .getPrayerTimes:
            return nil
        }
    }

    var formItems: [URLQueryItem]? {
        switch self {
        case .getPrayerTimes(_, let startDate, let endDate):
            return [
                URLQueryItem(name: "datestart", value: startDate),
                URLQueryItem(name: "dateend", value: endDate)
            ]
        }
    }

    var timeoutInterval: TimeInterval {
        switch self {
        case .getPrayerTimes:
            return 20
        }
    }
}
