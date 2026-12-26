//
//  HomeShortcutsViewModel.swift
//  hidayah-app
//

import Foundation
import Observation

/// Picks and orders the Home shortcuts, saving every change straight away.
@MainActor
@Observable
final class HomeShortcutsViewModel {
    private(set) var selected: [AppFeature]
    /// How many can be picked: more on a wide screen. A folded Duo keeps the
    /// wide range while more than an iPhone's worth is picked.
    let range: ClosedRange<Int>

    @ObservationIgnored private let store: UserDefaults?
    @ObservationIgnored private let availability: FeatureAvailability
    /// Saved shortcuts whose feature is turned off: not listed, but saved
    /// back so they return when the feature is turned on again.
    @ObservationIgnored private var hiddenSelected: [AppFeature]

    init(
        store: UserDefaults? = Storage.userDefaults,
        availability: FeatureAvailability = .all,
        isWide: Bool = false
    ) {
        self.store = store
        self.availability = availability

        let saved = HomeShortcuts.load(from: store)
        let picked = saved.filter(availability.isEnabled)
        let usesWideRange = isWide || picked.count > HomeShortcuts.limit
        self.range = usesWideRange ? HomeShortcuts.wideRange : 1...HomeShortcuts.limit
        // Lists what Home shows, extras included, so any of it can be removed.
        self.selected = usesWideRange
            ? HomeShortcuts.wideFeatures(picked: picked, isEnabled: availability.isEnabled)
            : picked
        self.hiddenSelected = saved.filter { !availability.isEnabled($0) }
    }

    /// Features not on Home yet, in Explore order.
    var available: [AppFeature] {
        availability.exploreFeatures.filter { !selected.contains($0) }
    }

    var canAdd: Bool {
        selected.count < range.upperBound
    }

    /// Home always keeps at least one shortcut beside "All", and enough to
    /// fill the row on a wide screen.
    var canRemove: Bool {
        selected.count > range.lowerBound
    }

    var isWide: Bool {
        range == HomeShortcuts.wideRange
    }

    var isDefault: Bool {
        selected == defaults
    }

    private var defaults: [AppFeature] {
        isWide
            ? HomeShortcuts.wideFeatures(picked: HomeShortcuts.defaults, isEnabled: availability.isEnabled)
            : HomeShortcuts.defaults.filter(availability.isEnabled)
    }

    func add(_ feature: AppFeature) {
        guard canAdd, !selected.contains(feature) else { return }
        selected.append(feature)
        save()
    }

    func remove(_ feature: AppFeature) {
        guard canRemove, let index = selected.firstIndex(of: feature) else { return }
        selected.remove(at: index)
        save()
    }

    func remove(atOffsets offsets: IndexSet) {
        guard selected.count - offsets.count >= range.lowerBound else { return }
        selected.remove(atOffsets: offsets)
        save()
    }

    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        selected.move(fromOffsets: source, toOffset: destination)
        save()
    }

    func resetToDefault() {
        selected = defaults
        hiddenSelected = HomeShortcuts.defaults.filter { !availability.isEnabled($0) }
        save()
    }

    private func save() {
        HomeShortcuts.save(selected + hiddenSelected, to: store)
    }
}
