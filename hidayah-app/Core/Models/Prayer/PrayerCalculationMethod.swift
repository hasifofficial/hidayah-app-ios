//
//  PrayerCalculationMethod.swift
//  hidayah-app
//

import Foundation

/// An authority's way of working out prayer times, as the Aladhan API
/// numbers them. The names are the authorities' own, so they aren't
/// localized.
struct PrayerCalculationMethod: Equatable, Identifiable, Sendable {
    let id: Int
    let name: String

    static let jakimID = 17
    static let muisID = 11
    static let kemenagID = 20

    static let all: [PrayerCalculationMethod] = [
        .init(id: jakimID, name: "Jabatan Kemajuan Islam Malaysia (JAKIM)"),
        .init(id: muisID, name: "Majlis Ugama Islam Singapura"),
        .init(id: kemenagID, name: "Kementerian Agama Republik Indonesia"),
        .init(id: 3, name: "Muslim World League"),
        .init(id: 4, name: "Umm Al-Qura University, Makkah"),
        .init(id: 5, name: "Egyptian General Authority of Survey"),
        .init(id: 1, name: "University of Islamic Sciences, Karachi"),
        .init(id: 2, name: "Islamic Society of North America"),
        .init(id: 15, name: "Moonsighting Committee Worldwide"),
        .init(id: 8, name: "Gulf Region"),
        .init(id: 16, name: "Dubai"),
        .init(id: 9, name: "Kuwait"),
        .init(id: 10, name: "Qatar"),
        .init(id: 23, name: "Ministry of Awqaf, Jordan"),
        .init(id: 13, name: "Diyanet İşleri Başkanlığı, Turkey"),
        .init(id: 18, name: "Tunisia"),
        .init(id: 19, name: "Algeria"),
        .init(id: 21, name: "Morocco"),
        .init(id: 12, name: "Union Organization Islamic de France"),
        .init(id: 22, name: "Comunidade Islamica de Lisboa"),
        .init(id: 14, name: "Spiritual Administration of Muslims of Russia"),
        .init(id: 7, name: "Institute of Geophysics, University of Tehran"),
        .init(id: 0, name: "Shia Ithna-Ashari, Leva Institute, Qum")
    ]

    static func name(forID id: Int) -> String? {
        all.first { $0.id == id }?.name
    }
}
