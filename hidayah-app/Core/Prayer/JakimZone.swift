//
//  JakimZone.swift
//  hidayah-app
//

import Foundation

/// One of the zones JAKIM publishes official prayer times for on e-Solat.
struct JakimZone: Codable, Equatable, Identifiable, Sendable {
    /// "WLY01".
    let id: String
    /// The districts in it, as e-Solat names them.
    let name: String
    /// Towns and places in the zone, for finding it from a location.
    let points: [Point]

    struct Point: Codable, Equatable, Sendable {
        let latitude: Double
        let longitude: Double
        /// Set for a small zone inside another, such as a mountain top: it
        /// only counts this close, in kilometres.
        var radius: Double? = nil
    }

    static func covers(timeZoneID: String) -> Bool {
        timeZoneID == "Asia/Kuala_Lumpur" || timeZoneID == "Asia/Kuching"
    }
}

/// JAKIM's zones, as the app's server keeps them (`/prayer/v1/my/zones.json`),
/// so a change of JAKIM's reaches the app without a release. A copy is
/// bundled as `JakimZones.json` for until the first download.
struct JakimZoneList: Codable, Equatable, Sendable {
    let format: Int
    /// "2027-01-02T00:00:00Z". The later of two lists is used.
    let updatedAt: String
    /// Goes up when JAKIM gives codes to other areas, so a code saved before
    /// can be told from the same code now. 1 is the list bundled in code up
    /// to 2.3, before Selangor had 9 zones and Sarawak 12.
    let version: Int
    /// By the version a code was saved from: the codes that stood for
    /// another area then, and the zones that cover it now, the main one
    /// first. Empty when nothing clearly does.
    let replacements: [String: [String: [String]]]
    /// In e-Solat's order.
    let zones: [JakimZone]

    /// The only format this build reads.
    static let supportedFormat = 1
    /// Farther than this from every point isn't in Malaysia.
    private static let maximumDistance = 120.0

    static let bundled: JakimZoneList = {
        guard let url = Bundle.main.url(forResource: "JakimZones", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode(JakimZoneList.self, from: data) else {
            assertionFailure("JakimZones.json is missing or unreadable")
            return JakimZoneList(format: supportedFormat, updatedAt: "", version: 1, replacements: [:], zones: [])
        }
        return list
    }()

    /// Whether the list can be read and makes sense.
    var isUsable: Bool {
        format == Self.supportedFormat
            && !zones.isEmpty
            && Set(zones.map(\.id)).count == zones.count
            && zones.allSatisfy { !$0.id.isEmpty && !$0.name.isEmpty }
    }

    /// Whether this should take the place of `other`. Going back to an
    /// earlier list means publishing it again with a later date.
    func replaces(_ other: JakimZoneList) -> Bool {
        isUsable && version >= other.version && updatedAt > other.updatedAt
    }

    func zone(_ id: String) -> JakimZone? {
        zones.first { $0.id == id }
    }

    /// The zone of the place nearest to the coordinates. JAKIM publishes no
    /// boundaries, so beside a border this can give the neighbouring zone;
    /// the user can choose another in Settings.
    func nearest(latitude: Double, longitude: Double) -> JakimZone? {
        Self.nearest(latitude: latitude, longitude: longitude, among: zones, within: Self.maximumDistance)
    }

    /// Whether a code saved from list `version` stood for another area, or
    /// might have.
    func wasReassigned(_ id: String, since version: Int) -> Bool {
        guard version < self.version else { return false }
        guard let changes = replacements["\(version)"] else { return true }
        return changes[id] != nil
    }

    /// The code now for a zone chosen from list `version`: where it was
    /// split, the part nearest to the place. Nil goes back to finding it
    /// from the place.
    func current(_ id: String, from version: Int, near place: PrayerPlace?) -> String? {
        guard wasReassigned(id, since: version) else { return zone(id)?.id }
        let parts = (replacements["\(version)"]?[id] ?? []).compactMap(zone)
        guard parts.count > 1, let place else { return parts.first?.id }
        return Self.nearest(
            latitude: place.latitude,
            longitude: place.longitude,
            among: parts,
            within: .infinity
        )?.id
    }

    private static func nearest(
        latitude: Double,
        longitude: Double,
        among zones: [JakimZone],
        within maximumDistance: Double
    ) -> JakimZone? {
        var best: (zone: JakimZone, distance: Double)?

        for zone in zones {
            for point in zone.points {
                let north = (point.latitude - latitude) * 111.2
                let east = (point.longitude - longitude) * 111.2 * cos(latitude * .pi / 180)
                var distance = (north * north + east * east).squareRoot()

                if let radius = point.radius {
                    guard distance <= radius else { continue }
                    // A special zone wins over the town below it.
                    distance *= 0.2
                }
                if distance < (best?.distance ?? maximumDistance) {
                    best = (zone, distance)
                }
            }
        }
        return best?.zone
    }
}
