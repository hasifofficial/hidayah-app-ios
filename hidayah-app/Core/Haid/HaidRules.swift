//
//  HaidRules.swift
//  hidayah-app
//
//  Per-madhab limits for haid and nifas, used only to show notices.
//  To be checked by someone with fiqh knowledge before release.
//

import Foundation

struct HaidRules: Equatable {
    /// The shortest haid, in days. Zero when the madhab sets none.
    let haidMinDays: Int
    let haidMaxDays: Int
    let nifasMaxDays: Int
    /// The fewest clean days between two haid.
    let minPurityDays: Int

    static func rules(for madhab: Madhab) -> HaidRules {
        switch madhab {
        case .shafii:
            return HaidRules(haidMinDays: 1, haidMaxDays: 15, nifasMaxDays: 60, minPurityDays: 15)
        case .hanafi:
            return HaidRules(haidMinDays: 3, haidMaxDays: 10, nifasMaxDays: 40, minPurityDays: 15)
        case .maliki:
            return HaidRules(haidMinDays: 0, haidMaxDays: 15, nifasMaxDays: 60, minPurityDays: 15)
        case .hanbali:
            return HaidRules(haidMinDays: 1, haidMaxDays: 15, nifasMaxDays: 40, minPurityDays: 13)
        }
    }

    func maxDays(for kind: BleedingKind) -> Int {
        switch kind {
        case .haid: return haidMaxDays
        case .nifas: return nifasMaxDays
        }
    }

    /// The notices for `period`, given its length in days (counting both its
    /// first and last day) and the period before it, if any.
    func notices(
        for period: HaidPeriod,
        lengthInDays: Int,
        cleanDaysSincePrevious: Int?,
        previousKind: BleedingKind?
    ) -> [HaidNotice] {
        var notices: [HaidNotice] = []
        let maxDays = maxDays(for: period.kind)

        if lengthInDays > maxDays {
            notices.append(.longerThanMaximum(kind: period.kind, days: maxDays))
        }

        if period.kind == .haid,
           !period.isOngoing,
           lengthInDays < haidMinDays {
            notices.append(.shorterThanMinimum(days: haidMinDays))
        }

        if period.kind == .haid,
           previousKind == .haid,
           let cleanDaysSincePrevious,
           cleanDaysSincePrevious < minPurityDays {
            notices.append(.purityShorterThanMinimum(days: minPurityDays))
        }

        return notices
    }
}
