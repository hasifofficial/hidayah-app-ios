//
//  HaidPeriod.swift
//  hidayah-app
//
//  Haid (menstruation) and nifas (postpartum bleeding) as the Haid & Nifas
//  screen logs them. Kept on the device only.
//

import Foundation

enum BleedingKind: String, Codable, CaseIterable, Sendable {
    case haid
    case nifas
}

/// The school whose limits the app uses for notices. It never changes what
/// she logged; it only decides which notices show.
enum Madhab: String, Codable, CaseIterable, Sendable {
    case shafii
    case hanafi
    case maliki
    case hanbali

    static let `default` = Madhab.shafii

    var displayName: String {
        switch self {
        case .shafii: return NSLocalizedString("haid_madhab_shafii", comment: "")
        case .hanafi: return NSLocalizedString("haid_madhab_hanafi", comment: "")
        case .maliki: return NSLocalizedString("haid_madhab_maliki", comment: "")
        case .hanbali: return NSLocalizedString("haid_madhab_hanbali", comment: "")
        }
    }
}

/// One stretch of bleeding. Dates are the start of the day. A period that
/// stopped and came back within the madhab maximum is kept as one period.
struct HaidPeriod: Identifiable, Equatable {
    let id: UUID
    var kind: BleedingKind
    var startDate: Date
    /// The last day of bleeding, inclusive. Nil while it is ongoing.
    var endDate: Date?
    /// Ramadans whose Qada offer she has answered (added or skipped), so it
    /// is never offered again.
    var qadaResolvedYears: [Int]
    /// Whether she has dismissed the ghusl reminder for this period.
    var isGhuslAcknowledged: Bool

    init(
        id: UUID = UUID(),
        kind: BleedingKind,
        startDate: Date,
        endDate: Date? = nil,
        qadaResolvedYears: [Int] = [],
        isGhuslAcknowledged: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.startDate = startDate
        self.endDate = endDate
        self.qadaResolvedYears = qadaResolvedYears
        self.isGhuslAcknowledged = isGhuslAcknowledged
    }

    var isOngoing: Bool {
        endDate == nil
    }
}

/// Ramadan days that fell inside a period.
struct RamadanOverlap: Equatable {
    let hijriYear: Int
    let days: Int
}

/// An offer to add Ramadan days from a period to the Qada ledger.
struct HaidQadaOffer: Equatable, Identifiable {
    let periodID: UUID
    let kind: BleedingKind
    let hijriYear: Int
    let days: Int

    var id: String { "\(periodID.uuidString)-\(hijriYear)" }
}

/// Something about a period that falls outside her madhab's limits. Shown
/// as a gentle note with a suggestion to ask a scholar; nothing changes.
enum HaidNotice: Equatable {
    /// A haid that ended sooner than the minimum.
    case shorterThanMinimum(days: Int)
    /// Bleeding past the madhab's maximum for its kind.
    case longerThanMaximum(kind: BleedingKind, days: Int)
    /// A haid that began before the minimum clean days after the previous one.
    case purityShorterThanMinimum(days: Int)
}
