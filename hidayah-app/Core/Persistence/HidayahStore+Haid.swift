//
//  HidayahStore+Haid.swift
//  hidayah-app
//
//  Haid & Nifas persistence. The model lives in HidayahStore.swift with the
//  schema; this file is app-only, as the widget never reads it.
//

import Foundation
import SwiftData

extension HidayahStore {
    /// Every period, oldest first.
    func loadHaidPeriods() -> [HaidPeriod] {
        fetch(
            FetchDescriptor<StoredHaidPeriod>(
                sortBy: [SortDescriptor(\.startDate)]
            )
        )
        .compactMap { stored in
            guard let kind = BleedingKind(rawValue: stored.kindRawValue) else {
                return nil
            }
            return HaidPeriod(
                id: stored.id,
                kind: kind,
                startDate: stored.startDate,
                endDate: stored.endDate,
                qadaResolvedYears: stored.qadaResolvedYears,
                isGhuslAcknowledged: stored.isGhuslAcknowledged
            )
        }
    }

    /// Inserts `period`, or updates the stored one with the same ID.
    func saveHaidPeriod(_ period: HaidPeriod) {
        if let existing = haidPeriod(period.id) {
            existing.kindRawValue = period.kind.rawValue
            existing.startDate = period.startDate
            existing.endDate = period.endDate
            existing.qadaResolvedYears = period.qadaResolvedYears
            existing.isGhuslAcknowledged = period.isGhuslAcknowledged
        } else {
            context.insert(
                StoredHaidPeriod(
                    id: period.id,
                    kindRawValue: period.kind.rawValue,
                    startDate: period.startDate,
                    endDate: period.endDate,
                    qadaResolvedYears: period.qadaResolvedYears,
                    isGhuslAcknowledged: period.isGhuslAcknowledged
                )
            )
        }
        save()
    }

    func deleteHaidPeriod(id: UUID) {
        if let stored = haidPeriod(id) {
            context.delete(stored)
            save()
        }
    }

    private func haidPeriod(_ id: UUID) -> StoredHaidPeriod? {
        var descriptor = FetchDescriptor<StoredHaidPeriod>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return fetch(descriptor).first
    }
}
