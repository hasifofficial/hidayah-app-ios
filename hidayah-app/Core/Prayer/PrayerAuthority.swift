//
//  PrayerAuthority.swift
//  hidayah-app
//

import Foundation

/// A country's religious authority whose own published times the app shows
/// in that country, in place of calculated ones.
enum PrayerAuthority: Equatable, Sendable {
    /// Malaysia, from e-Solat.
    case jakim
    /// Singapore, from MUIS's yearly timetable on the app's server.
    case muis
    /// Indonesia, from Kemenag's city timetables on the app's server.
    case kemenag

    /// Aladhan's id for the authority's method, used when its own times
    /// can't be had.
    var methodID: Int {
        switch self {
        case .jakim: return PrayerCalculationMethod.jakimID
        case .muis: return PrayerCalculationMethod.muisID
        case .kemenag: return PrayerCalculationMethod.kemenagID
        }
    }

    var source: PrayerTimesSource {
        switch self {
        case .jakim: return .eSolat
        case .muis: return .muis
        case .kemenag: return .kemenag
        }
    }

    var methodName: String? {
        PrayerCalculationMethod.name(forID: methodID)
    }

    /// The authority a method id stands for, if any.
    init?(methodID: Int) {
        switch methodID {
        case PrayerCalculationMethod.jakimID: self = .jakim
        case PrayerCalculationMethod.muisID: self = .muis
        case PrayerCalculationMethod.kemenagID: self = .kemenag
        default: return nil
        }
    }

    /// The authority of the country a place's time zone is in, for the
    /// Automatic method.
    init?(timeZoneID: String) {
        if JakimZone.covers(timeZoneID: timeZoneID) {
            self = .jakim
        } else if Self.coversSingapore(timeZoneID: timeZoneID) {
            self = .muis
        } else if KemenagCity.covers(timeZoneID: timeZoneID) {
            self = .kemenag
        } else {
            return nil
        }
    }

    static func coversSingapore(timeZoneID: String) -> Bool {
        timeZoneID == "Asia/Singapore"
    }
}
