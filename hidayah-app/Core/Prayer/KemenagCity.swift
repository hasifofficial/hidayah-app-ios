//
//  KemenagCity.swift
//  hidayah-app
//

import Foundation

/// One of the cities and regencies (kota and kabupaten) Kemenag publishes
/// official prayer times for. The list is bundled as `KemenagCities.json`,
/// a copy of `/prayer/v1/id/cities.json` on the app's server.
struct KemenagCity: Codable, Equatable, Identifiable, Sendable {
    /// "dki-jakarta/kota-jakarta": also the path of its timetable.
    let id: String
    /// "Kota Jakarta".
    let name: String
    /// "DKI Jakarta".
    let province: String
    let timeZone: String
    /// The city's or regency's seat, as Kemenag gives it.
    let latitude: Double
    let longitude: Double

    /// Farther than this from every seat isn't in Indonesia. Regencies in
    /// Papua and Kalimantan are large, so it's generous.
    private static let maximumDistance = 250.0

    static func covers(timeZoneID: String) -> Bool {
        ["Asia/Jakarta", "Asia/Pontianak", "Asia/Makassar", "Asia/Jayapura"].contains(timeZoneID)
    }

    static func city(_ id: String) -> KemenagCity? {
        all.first { $0.id == id }
    }

    /// The city whose seat is nearest to the coordinates. Kemenag publishes
    /// no boundaries, so near a border this can be the neighbouring city;
    /// the user can choose another in Settings.
    static func nearest(latitude: Double, longitude: Double, in cities: [KemenagCity] = all) -> KemenagCity? {
        var best: (city: KemenagCity, distance: Double)?
        for city in cities {
            let north = (city.latitude - latitude) * 111.2
            let east = (city.longitude - longitude) * 111.2 * cos(latitude * .pi / 180)
            let distance = (north * north + east * east).squareRoot()
            if distance < (best?.distance ?? maximumDistance) {
                best = (city, distance)
            }
        }
        return best?.city
    }

    /// By province, then name, as they're listed in Settings.
    static let all: [KemenagCity] = load()

    private struct File: Decodable {
        let cities: [KemenagCity]
    }

    private static func load() -> [KemenagCity] {
        guard let url = Bundle.main.url(forResource: "KemenagCities", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else {
            assertionFailure("KemenagCities.json is missing or unreadable")
            return []
        }
        return file.cities.sorted { ($0.province, $0.name) < ($1.province, $1.name) }
    }
}
