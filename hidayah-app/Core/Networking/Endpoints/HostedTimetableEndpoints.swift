//
//  HostedTimetableEndpoints.swift
//  hidayah-app
//

import Foundation

/// Official timetables the app's own server keeps for authorities with no
/// API of their own. They're made once a year by the scripts in the
/// hidayah-app-landing-page repo (`scripts/prayer_sg.py`, `prayer_id.py`).
enum HostedTimetableEndpoints {
    /// "/prayer/v1/sg/2027.json".
    case singapore(year: Int)
    /// "/prayer/v1/id/2027/dki-jakarta/kota-jakarta.json".
    case indonesia(city: String, year: Int)
    /// JAKIM's zones: "/prayer/v1/my/zones.json".
    case jakimZones
}

extension HostedTimetableEndpoints: Endpoint {
    var host: String {
        return "hidayah.hasifofficial.com"
    }

    /// v1 is the file format; a new format gets a new folder, so older
    /// builds keep reading theirs.
    var path: String {
        switch self {
        case .singapore(let year):
            return "/prayer/v1/sg/\(year).json"
        case .indonesia(let city, let year):
            return "/prayer/v1/id/\(year)/\(city).json"
        case .jakimZones:
            return "/prayer/v1/my/zones.json"
        }
    }

    var method: RequestMethod {
        return .get
    }

    var header: [String: String]? {
        return ["Accept": "application/json"]
    }

    var body: [String: String]? {
        return nil
    }

    /// The app keeps its own copy of the times, so it only asks when it
    /// wants the latest, such as a year that wasn't up yet.
    var cachePolicy: URLRequest.CachePolicy {
        return .reloadIgnoringLocalCacheData
    }

    var timeoutInterval: TimeInterval {
        switch self {
        case .singapore, .indonesia:
            return 20
        case .jakimZones:
            // The times wait for it, and the saved list will do.
            return 8
        }
    }
}
