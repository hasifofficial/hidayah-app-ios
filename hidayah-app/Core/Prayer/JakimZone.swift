//
//  JakimZone.swift
//  hidayah-app
//

import Foundation

/// One of the zones JAKIM publishes official prayer times for on e-Solat.
struct JakimZone: Equatable, Identifiable, Sendable {
    /// "WLY01".
    let id: String
    /// The districts in it, as e-Solat names them.
    let name: String
    /// Towns and places in the zone, for finding it from a location. Empty
    /// for a zone that can only be chosen by hand.
    let points: [Point]

    struct Point: Equatable, Sendable {
        let latitude: Double
        let longitude: Double
        /// Set for a small zone inside another, such as a mountain top: it
        /// only counts this close, in kilometres.
        var radius: Double? = nil
    }

    /// Farther than this from every point isn't in Malaysia.
    private static let maximumDistance = 120.0

    static func covers(timeZoneID: String) -> Bool {
        timeZoneID == "Asia/Kuala_Lumpur" || timeZoneID == "Asia/Kuching"
    }

    static func zone(_ id: String) -> JakimZone? {
        all.first { $0.id == id }
    }

    /// The zone of the place nearest to the coordinates. JAKIM publishes no
    /// boundaries, so beside a border this can give the neighbouring zone;
    /// the user can choose another in Settings.
    static func nearest(latitude: Double, longitude: Double) -> JakimZone? {
        var best: (zone: JakimZone, distance: Double)?

        for zone in all {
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

    private static func make(_ id: String, _ name: String, _ points: [(Double, Double)]) -> JakimZone {
        JakimZone(id: id, name: name, points: points.map { Point(latitude: $0.0, longitude: $0.1) })
    }

    private static func make(_ id: String, _ name: String, near points: [(Double, Double, Double?)]) -> JakimZone {
        JakimZone(id: id, name: name, points: points.map {
            Point(latitude: $0.0, longitude: $0.1, radius: $0.2)
        })
    }

    /// In e-Solat's order.
    static let all: [JakimZone] = [
        make("JHR01", "Pulau Aur dan Pulau Pemanggil", [
            (2.45, 104.52), (2.58, 104.33)
        ] as [(Double, Double)]),
        make("JHR02", "Johor Bahru, Kota Tinggi, Mersing, Kulai", [
            (1.49, 103.74), (1.66, 103.6), (1.74, 103.9), (2.43, 103.84), (1.4, 104.13), (1.42, 103.63),
            (1.83, 103.66), (2.27, 103.86), (2.4, 103.6), (1.56, 104.23), (1.93, 104.11), (1.47, 103.9),
            (2.0, 103.7)
        ] as [(Double, Double)]),
        make("JHR03", "Kluang, Pontian", [
            (2.03, 103.32), (1.49, 103.39), (1.83, 103.3), (2.25, 103.55), (1.51, 103.51),
            (1.63, 103.28), (1.33, 103.45), (1.82, 103.47), (2.19, 103.2), (2.1, 103.28)
        ] as [(Double, Double)]),
        make("JHR04", "Batu Pahat, Muar, Segamat, Gemas Johor, Tangkak", [
            (1.85, 102.93), (2.04, 102.57), (2.51, 102.82), (2.58, 102.62), (2.27, 102.54),
            (2.01, 103.06), (2.38, 103.02), (2.32, 103.12), (2.15, 102.77), (1.67, 103.15),
            (1.91, 103.18), (2.57, 102.72), (2.33, 102.85), (1.98, 102.88), (2.25, 103.04)
        ] as [(Double, Double)]),
        make("KDH01", "Kota Setar, Kubang Pasu, Pokok Sena (Daerah Kecil)", [
            (6.12, 100.37), (6.27, 100.42), (6.17, 100.52), (6.43, 100.43), (6.5, 100.42), (6.1, 100.3),
            (6.38, 100.3), (6.25, 100.28), (6.46, 100.5)
        ] as [(Double, Double)]),
        make("KDH02", "Kuala Muda, Yan, Pendang", [
            (5.65, 100.49), (5.8, 100.37), (5.99, 100.48), (5.82, 100.48), (5.73, 100.51),
            (5.58, 100.36), (5.68, 100.37), (5.98, 100.61), (5.6, 100.57), (5.9, 100.38)
        ] as [(Double, Double)]),
        make("KDH03", "Padang Terap, Sik", [
            (6.25, 100.61), (5.81, 100.74), (6.5, 100.66), (6.17, 100.75), (5.95, 100.82),
            (6.25, 100.78), (5.82, 100.63), (6.1, 100.95)
        ] as [(Double, Double)]),
        make("KDH04", "Baling", [
            (5.67, 100.92), (5.65, 100.83), (5.6, 100.65), (5.8, 100.92)
        ] as [(Double, Double)]),
        make("KDH05", "Bandar Baharu, Kulim", [
            (5.37, 100.56), (5.13, 100.5), (5.21, 100.62), (5.51, 100.55), (5.43, 100.53),
            (5.47, 100.65), (5.35, 100.68)
        ] as [(Double, Double)]),
        make("KDH06", "Langkawi", [
            (6.35, 99.8), (6.32, 99.84), (6.29, 99.73), (6.43, 99.76)
        ] as [(Double, Double)]),
        make("KDH07", "Puncak Gunung Jerai", near: [
            (5.79, 100.43, 3)
        ] as [(Double, Double, Double?)]),
        make("KTN01", "Bachok, Kota Bharu, Machang, Pasir Mas, Pasir Puteh, Tanah Merah, Tumpat, Kuala Krai, Mukim Chiku", [
            (6.13, 102.24), (6.07, 102.4), (5.77, 102.22), (6.04, 102.14), (5.83, 102.4), (5.81, 102.15),
            (6.2, 102.17), (5.53, 102.2), (5.38, 102.23), (5.38, 102.02), (4.95, 102.2), (6.02, 101.98),
            (4.93, 102.4), (5.8, 101.95), (5.5, 101.98), (4.75, 102.37)
        ] as [(Double, Double)]),
        make("KTN02", "Gua Musang (Galas, Bertam), Jeli, Lojing", [
            (4.88, 101.97), (5.7, 101.84), (4.72, 101.48), (4.95, 101.78), (5.15, 101.95), (5.0, 101.6),
            (5.79, 101.88), (4.9, 101.77), (5.6, 101.7), (4.7, 101.92), (5.15, 101.6), (4.72, 101.9)
        ] as [(Double, Double)]),
        make("MLK01", "Seluruh Negeri Melaka", [
            (2.2, 102.25), (2.38, 102.21), (2.31, 102.43), (2.35, 102.11), (2.15, 102.43),
            (2.45, 102.23), (2.39, 102.38)
        ] as [(Double, Double)]),
        make("NGS01", "Tampin, Jempol", [
            (2.47, 102.23), (2.81, 102.4), (2.58, 102.6), (2.53, 102.4), (2.72, 102.51), (2.95, 102.45),
            (2.75, 102.65), (2.47, 102.42)
        ] as [(Double, Double)]),
        make("NGS02", "Jelebu, Kuala Pilah, Rembau", [
            (2.94, 102.07), (2.74, 102.25), (2.59, 102.09), (3.0, 102.0), (3.0, 102.25), (2.8, 102.3),
            (2.58, 102.28), (2.6, 102.06)
        ] as [(Double, Double)]),
        make("NGS03", "Port Dickson, Seremban", [
            (2.73, 101.94), (2.52, 101.8), (2.81, 101.8), (2.57, 101.83), (2.42, 101.94), (2.87, 101.94),
            (2.49, 102.0), (2.58, 101.96)
        ] as [(Double, Double)]),
        make("PHG01", "Pulau Tioman", [
            (2.8, 104.17)
        ] as [(Double, Double)]),
        make("PHG02", "Kuantan, Pekan, Muadzam Shah", [
            (3.81, 103.33), (3.49, 103.39), (3.06, 103.08), (3.7, 103.1), (3.14, 103.44), (3.92, 103.03),
            (4.12, 103.39), (3.43, 102.92), (3.47, 103.13), (3.88, 103.15), (4.05, 103.0)
        ] as [(Double, Double)]),
        make("PHG03", "Jerantut, Temerloh, Maran, Bera, Chenor, Jengka", [
            (3.94, 102.36), (3.45, 102.42), (3.58, 102.77), (3.27, 102.45), (3.49, 102.6),
            (3.78, 102.55), (4.38, 102.4), (3.48, 102.35), (3.5, 102.19), (3.25, 102.41), (3.7, 102.37),
            (3.7, 102.9), (4.1, 102.45), (3.12, 102.38), (3.1, 102.6), (3.97, 102.2), (4.5, 102.55),
            (3.65, 102.7), (4.35, 102.65), (3.95, 102.75)
        ] as [(Double, Double)]),
        make("PHG04", "Bentong, Lipis, Raub", [
            (3.52, 101.91), (4.18, 102.05), (3.79, 101.86), (3.41, 102.03), (4.65, 102.02),
            (4.02, 101.97), (3.9, 101.83), (4.25, 101.8), (4.23, 101.98), (3.48, 102.0), (3.18, 102.02),
            (4.13, 102.03), (4.4, 102.18), (4.25, 101.68), (3.87, 101.72), (3.8, 102.05), (4.4, 101.85)
        ] as [(Double, Double)]),
        make("PHG05", "Genting Sempah, Janda Baik, Bukit Tinggi", [
            (3.33, 101.86), (3.35, 101.83), (3.35, 101.79)
        ] as [(Double, Double)]),
        make("PHG06", "Cameron Highlands, Genting Highlands, Bukit Fraser", near: [
            (4.47, 101.38, nil), (4.41, 101.39, nil), (4.57, 101.41, nil), (3.42, 101.79, 5),
            (3.71, 101.74, 5), (4.59, 101.42, nil), (4.38, 101.47, nil)
        ] as [(Double, Double, Double?)]),
        make("PHG07", "Rompin, Endau, Pontian", [
            (2.8, 103.48), (2.65, 103.6), (2.88, 103.45), (2.65, 103.4), (3.02, 103.28)
        ] as [(Double, Double)]),
        make("PLS01", "Kangar, Padang Besar, Arau", [
            (6.44, 100.2), (6.43, 100.27), (6.66, 100.32), (6.4, 100.13), (6.53, 100.24)
        ] as [(Double, Double)]),
        make("PNG01", "Seluruh Negeri Pulau Pinang", [
            (5.41, 100.33), (5.36, 100.46), (5.4, 100.37), (5.3, 100.26), (5.35, 100.23), (5.17, 100.48),
            (5.52, 100.43), (5.46, 100.21), (5.28, 100.48)
        ] as [(Double, Double)]),
        make("PRK01", "Tapah, Slim River, Tanjung Malim", [
            (4.2, 101.26), (3.83, 101.4), (3.69, 101.52), (4.11, 101.29), (3.99, 101.31), (3.89, 101.38),
            (4.24, 101.19), (3.75, 101.35), (3.92, 101.5)
        ] as [(Double, Double)]),
        make("PRK02", "Kuala Kangsar, Sg. Siput, Ipoh, Batu Gajah, Kampar", [
            (4.6, 101.08), (4.77, 100.94), (4.82, 101.07), (4.47, 101.04), (4.31, 101.15), (4.93, 101.1),
            (4.67, 101.16), (4.47, 101.17), (4.6, 100.88), (4.78, 100.85), (4.35, 101.12), (4.7, 101.25),
            (4.42, 100.99), (4.95, 101.25), (4.95, 100.98), (4.6, 101.28)
        ] as [(Double, Double)]),
        make("PRK03", "Lenggong, Pengkalan Hulu, Grik", [
            (5.11, 100.97), (5.71, 101.0), (5.42, 101.13), (5.22, 101.08), (5.6, 101.05), (5.0, 100.98)
        ] as [(Double, Double)]),
        make("PRK04", "Temengor, Belum", [
            (5.32, 101.35), (5.65, 101.45), (5.8, 101.45), (5.15, 101.38), (5.55, 101.35)
        ] as [(Double, Double)]),
        make("PRK05", "Kg Gajah, Teluk Intan, Bagan Datuk, Seri Iskandar, Beruas, Parit, Lumut, Sitiawan, Pulau Pangkor", [
            (4.02, 101.02), (4.36, 100.98), (4.23, 100.63), (4.22, 100.7), (4.22, 100.55),
            (3.99, 100.79), (4.5, 100.78), (4.47, 100.91), (4.18, 100.94), (3.88, 100.93),
            (4.46, 100.63), (4.08, 101.13), (4.35, 100.88), (4.35, 100.58), (4.05, 101.17),
            (4.3, 100.76)
        ] as [(Double, Double)]),
        make("PRK06", "Selama, Taiping, Bagan Serai, Parit Buntar", [
            (4.85, 100.74), (5.22, 100.69), (5.01, 100.54), (5.13, 100.49), (5.0, 100.43),
            (4.84, 100.63), (4.69, 100.7), (4.98, 100.8), (4.95, 100.63), (4.79, 100.73), (5.08, 100.6),
            (5.15, 100.72), (4.58, 100.65), (5.15, 100.82)
        ] as [(Double, Double)]),
        make("PRK07", "Bukit Larut", near: [
            (4.86, 100.79, 3)
        ] as [(Double, Double, Double?)]),
        make("SBH01", "Bahagian Sandakan (Timur), Bukit Garam, Semawang, Temanggong, Tambisan, Bandar Sandakan, Sukau", [
            (5.84, 118.06), (5.53, 117.85), (5.51, 118.28), (5.45, 119.12), (5.85, 117.8), (5.4, 118.75),
            (5.4, 117.93), (5.25, 118.85), (5.68, 118.38)
        ] as [(Double, Double)]),
        make("SBH02", "Beluran, Telupid, Pinangah, Terusan, Kuamut, Bahagian Sandakan (Barat)", [
            (5.89, 117.55), (5.63, 117.13), (5.05, 116.75), (6.2, 117.4), (5.22, 117.5), (5.27, 116.98),
            (6.45, 117.4), (5.05, 117.05), (5.4, 117.45), (6.65, 117.45), (4.95, 117.1), (5.75, 117.35)
        ] as [(Double, Double)]),
        make("SBH03", "Lahad Datu, Silabukan, Kunak, Sahabat, Semporna, Tungku, Bahagian Tawau  (Timur)", [
            (5.03, 118.33), (4.68, 118.25), (4.48, 118.61), (5.02, 118.88), (5.1, 119.1), (5.05, 118.52),
            (4.96, 117.8), (5.18, 118.2), (4.45, 118.7)
        ] as [(Double, Double)]),
        make("SBH04", "Bandar Tawau, Balong, Merotai, Kalabakan, Bahagian Tawau (Barat)", [
            (4.25, 117.89), (4.4, 118.15), (4.35, 117.75), (4.42, 117.48), (4.6, 117.15), (4.62, 117.45),
            (4.2, 117.75), (4.45, 117.1), (4.28, 118.05)
        ] as [(Double, Double)]),
        make("SBH05", "Kudat, Kota Marudu, Pitas, Pulau Banggi, Bahagian Kudat", [
            (6.88, 116.84), (6.49, 116.77), (6.71, 117.05), (7.25, 117.2), (6.65, 116.78), (6.6, 117.15),
            (6.5, 116.85)
        ] as [(Double, Double)]),
        make("SBH06", "Gunung Kinabalu", near: [
            (6.075, 116.558, 6)
        ] as [(Double, Double, Double?)]),
        make("SBH07", "Kota Kinabalu, Ranau, Kota Belud, Tuaran, Penampang, Papar, Putatan, Bahagian Pantai Barat", [
            (5.98, 116.07), (5.97, 116.68), (6.35, 116.43), (6.18, 116.23), (5.92, 116.12),
            (5.73, 115.93), (5.9, 116.05), (5.58, 115.86), (5.99, 116.58), (6.13, 116.27), (6.2, 116.8),
            (6.05, 116.72), (5.9, 116.95), (5.53, 115.83), (5.85, 116.25)
        ] as [(Double, Double)]),
        make("SBH08", "Pensiangan, Keningau, Tambunan, Nabawan, Bahagian Pendalaman (Atas)", [
            (5.34, 116.16), (5.67, 116.36), (5.05, 116.45), (4.55, 116.32), (5.15, 116.3), (4.7, 116.48),
            (5.48, 116.27), (4.6, 116.65), (5.4, 116.2), (4.9, 116.75)
        ] as [(Double, Double)]),
        make("SBH09", "Beaufort, Kuala Penyu, Sipitang, Tenom, Long Pasia, Membakut, Weston, Bahagian Pendalaman (Bawah)", [
            (5.35, 115.75), (5.58, 115.6), (5.08, 115.55), (5.13, 115.95), (4.4, 115.72), (5.47, 115.8),
            (5.22, 115.6), (5.23, 115.98), (4.92, 115.92), (4.6, 115.8), (4.9, 115.68), (4.7, 116.0)
        ] as [(Double, Double)]),
        make("SGR01", "Gombak, Petaling, Sepang, Hulu Langat, Hulu Selangor, Shah Alam", [
            (3.07, 101.52), (3.11, 101.61), (3.25, 101.65), (2.69, 101.75), (2.99, 101.79),
            (3.11, 101.82), (3.56, 101.66), (3.32, 101.58), (2.92, 101.65), (2.74, 101.7), (3.36, 101.6),
            (3.46, 101.64), (3.63, 101.57), (3.05, 101.58), (2.95, 101.85), (3.21, 101.57),
            (3.0, 101.62), (3.24, 101.65), (2.86, 101.68), (2.82, 101.73), (3.43, 101.67),
            (2.65, 101.71), (3.15, 101.76), (3.4, 101.48), (3.42, 101.55), (3.6, 101.75)
        ] as [(Double, Double)]),
        make("SGR02", "Kuala Selangor, Sabak Bernam", [
            (3.34, 101.25), (3.77, 100.99), (3.43, 101.18), (3.51, 101.1), (3.67, 100.98),
            (3.38, 101.41), (3.23, 101.31), (3.31, 101.39), (3.55, 101.25), (3.73, 101.1), (3.7, 101.22)
        ] as [(Double, Double)]),
        make("SGR03", "Klang, Kuala Langat", [
            (3.04, 101.45), (2.81, 101.5), (3.0, 101.39), (3.14, 101.38), (2.88, 101.5), (3.02, 101.26),
            (2.75, 101.44), (2.93, 101.46), (2.66, 101.56), (2.88, 101.37), (3.13, 101.44)
        ] as [(Double, Double)]),
        make("SWK01", "Limbang, Lawas, Sundar, Trusan", [
            (4.75, 115.0), (4.85, 115.4), (4.9, 115.23), (4.77, 115.3), (3.97, 115.62), (4.5, 114.93),
            (4.22, 115.58), (4.6, 115.5), (4.1, 115.2), (4.95, 115.52)
        ] as [(Double, Double)]),
        make("SWK02", "Miri, Niah, Bekenu, Sibuti, Marudi", [
            (4.4, 113.99), (3.85, 113.72), (4.06, 113.85), (4.18, 114.32), (3.98, 113.78),
            (3.74, 115.45), (3.77, 114.4), (4.05, 114.81), (3.8, 113.76), (3.4, 114.6), (3.3, 114.85),
            (3.97, 115.07), (3.2, 115.4), (3.9, 114.1), (3.17, 115.23), (4.0, 114.1), (3.05, 114.9),
            (3.45, 114.25)
        ] as [(Double, Double)]),
        make("SWK03", "Pandan, Belaga, Suai, Tatau, Sebauh, Bintulu", [
            (3.17, 113.04), (2.88, 112.86), (3.11, 113.27), (2.7, 113.78), (3.6, 113.55), (3.05, 113.35),
            (2.76, 114.05), (2.65, 114.37), (2.95, 113.9), (3.15, 113.7), (2.9, 114.65), (3.05, 113.55),
            (2.7, 113.1), (2.1, 114.4), (2.45, 113.95), (2.4, 114.4)
        ] as [(Double, Double)]),
        make("SWK04", "Sibu, Mukah, Dalat, Song, Igan, Oya, Balingian, Kanowit, Kapit", [
            (2.29, 111.83), (2.9, 112.1), (2.74, 111.94), (2.01, 112.55), (2.82, 111.72), (2.86, 111.88),
            (2.94, 112.54), (2.1, 112.15), (2.02, 112.94), (2.52, 112.32), (2.27, 113.08), (2.15, 112.0),
            (1.8, 113.2), (1.9, 113.75), (1.6, 114.1), (2.0, 113.4), (1.75, 112.6), (2.15, 113.75),
            (1.65, 113.45)
        ] as [(Double, Double)]),
        make("SWK05", "Sarikei, Matu, Julau, Rajang, Daro, Bintangor, Belawai", [
            (2.13, 111.52), (2.68, 111.53), (2.02, 111.92), (2.52, 111.43), (2.17, 111.64),
            (2.23, 111.22), (2.15, 111.22), (1.88, 111.68), (1.8, 111.9), (2.15, 111.35)
        ] as [(Double, Double)]),
        make("SWK06", "Lubok Antu, Sri Aman, Roban, Debak, Kabong, Lingga, Engkelili, Betong, Spaoh, Pusa, Saratok", [
            (1.24, 111.46), (1.41, 111.53), (1.74, 111.35), (1.04, 111.83), (1.9, 111.4), (1.57, 111.43),
            (1.87, 111.1), (1.35, 111.18), (1.14, 111.66), (1.47, 111.44), (1.62, 111.27), (1.2, 112.05),
            (1.45, 111.75), (1.72, 111.58)
        ] as [(Double, Double)]),
        make("SWK07", "Serian, Simunjan, Samarahan, Sebuyau, Meludam", [
            (1.46, 110.5), (1.17, 110.57), (1.39, 110.75), (1.52, 110.93), (1.55, 110.6), (1.02, 110.36),
            (1.05, 110.75), (1.62, 111.05), (1.55, 110.75), (1.33, 110.42), (1.25, 110.7)
        ] as [(Double, Double)]),
        make("SWK08", "Kuching, Bau, Lundu, Sematan", [
            (1.55, 110.35), (1.42, 110.15), (1.67, 109.85), (1.8, 109.77), (1.25, 110.28),
            (1.74, 110.32), (1.68, 110.45), (2.02, 109.64)
        ] as [(Double, Double)]),
        make("SWK09", "Zon Khas (Kampung Patarikan)", [] as [(Double, Double)]),
        make("TRG01", "Kuala Terengganu, Marang, Kuala Nerus", [
            (5.33, 103.13), (5.21, 103.21), (5.38, 103.08), (5.03, 103.3), (5.22, 103.1), (5.35, 103.13),
            (5.45, 103.05), (5.12, 103.2)
        ] as [(Double, Double)]),
        make("TRG02", "Besut, Setiu", [
            (5.83, 102.55), (5.73, 102.5), (5.58, 102.72), (5.53, 102.75), (5.83, 102.56),
            (5.45, 102.75), (5.53, 102.95), (5.6, 102.5), (5.92, 102.73), (5.63, 102.8), (5.37, 102.88)
        ] as [(Double, Double)]),
        make("TRG03", "Hulu Terengganu", [
            (5.07, 103.01), (5.0, 102.75), (5.07, 103.08), (4.95, 102.6), (4.8, 102.75), (5.19, 103.02),
            (5.02, 102.92), (5.25, 102.85), (5.15, 102.6)
        ] as [(Double, Double)]),
        make("TRG04", "Dungun, Kemaman", [
            (4.76, 103.42), (4.23, 103.42), (4.64, 103.44), (4.52, 103.45), (4.63, 103.0), (4.76, 103.2),
            (4.15, 103.15), (4.35, 103.48), (4.25, 103.2), (4.93, 103.2), (4.6, 102.95), (4.35, 103.05)
        ] as [(Double, Double)]),
        make("WLY01", "Kuala Lumpur, Putrajaya", [
            (3.14, 101.69), (2.93, 101.69), (3.09, 101.73), (3.21, 101.64), (3.2, 101.71),
            (3.06, 101.68), (3.19, 101.66)
        ] as [(Double, Double)]),
        make("WLY02", "Labuan", [
            (5.3, 115.23)
        ] as [(Double, Double)])
    ]
}
