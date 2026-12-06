//
//  QuranNote.swift
//  hidayah-app
//

import Foundation

/// Free text the reader wrote on one ayah. Each ayah holds at most one
/// note; writing again edits it.
struct QuranNote: Identifiable, Hashable {
    let id: UUID
    let surahNumber: Int
    let numberInSurah: Int
    var text: String
    let createdAt: Date
    var updatedAt: Date

    /// "18:10", the way readers cite an ayah.
    var reference: String {
        "\(surahNumber):\(numberInSurah)"
    }
}

/// Where the reader last stopped, in List or Mushaf mode.
struct QuranLastRead: Codable, Equatable {
    let surahNumber: Int
    let numberInSurah: Int
    let updatedAt: Date
}
