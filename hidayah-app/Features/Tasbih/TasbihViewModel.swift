//
//  TasbihViewModel.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation
import Observation
import SwiftUI

struct TasbihPhrase {
    let nameKey: String
    let arabic: String
}

@MainActor
@Observable
final class TasbihViewModel {
    /// Quick picks offered for the free-count vibration. Any other
    /// positive number can be typed in.
    static let vibrateIntervalPresets = [33, 99, 100, 1000]
    static let maxVibrateInterval = 100_000

    let target = 33
    let phrases: [TasbihPhrase] = [
        TasbihPhrase(
            nameKey: "tasbih_phrase_1_title",
            arabic: "سُبْحَانَ ٱللَّٰهِ"
        ),
        TasbihPhrase(
            nameKey: "tasbih_phrase_2_title",
            arabic: "ٱلْحَمْدُ لِلَّٰهِ"
        ),
        TasbihPhrase(
            nameKey: "tasbih_phrase_3_title",
            arabic: "ٱللَّٰهُ أَكْبَرُ"
        )
    ]

    var phraseIndex = 0
    var count = 0
    var freeCount = 0
    var isFreeCount = false
    var isCompleting = false
    var showCompletion = false

    /// In free count, vibrate each time the count reaches a multiple of
    /// this number. `nil` turns the vibration off. Saved straight away.
    var vibrateInterval: Int? {
        didSet {
            guard vibrateInterval != oldValue else { return }
            store?.set(vibrateInterval ?? 0, forKey: Self.vibrateIntervalKey)
        }
    }

    /// The numbers listed in the vibrate menu, smallest first: the presets
    /// plus the saved custom number when it is not one of them.
    var vibrateIntervalOptions: [Int] {
        var options = Set(Self.vibrateIntervalPresets)
        if let vibrateInterval {
            options.insert(vibrateInterval)
        }
        return options.sorted()
    }

    @ObservationIgnored private let store: UserDefaults?
    /// Vibrates when a round reaches 33, or free count reaches a multiple
    /// of `vibrateInterval`.
    @ObservationIgnored private let onReachTarget: () -> Void

    /// Matches `Storage.StorageKey.tasbihFreeCountVibrateInterval`; spelled
    /// out because the Watch target does not build `Storage`.
    static let vibrateIntervalKey = "tasbihFreeCountVibrateInterval"

    #if os(watchOS)
    static var defaultStore: UserDefaults? { .standard }
    #else
    static var defaultStore: UserDefaults? { Storage.userDefaults }
    #endif

    init(
        store: UserDefaults? = TasbihViewModel.defaultStore,
        onReachTarget: @escaping () -> Void = { AppHaptics.vibrate() }
    ) {
        self.store = store
        self.onReachTarget = onReachTarget

        let saved = store?.integer(forKey: Self.vibrateIntervalKey) ?? 0
        self.vibrateInterval = saved > 0 ? saved : nil
    }

    var currentPhrase: TasbihPhrase {
        phrases[phraseIndex]
    }

    var progress: Double {
        guard target > 0 else { return 0 }
        return min(Double(count) / Double(target), 1)
    }

    var displayedCount: Int {
        isFreeCount ? freeCount : count
    }

    var canDecrement: Bool {
        displayedCount > 0 && !isCompleting
    }

    func toggleFreeCount() {
        isFreeCount.toggle()
    }

    /// Sets the free-count vibration; `nil`, zero or less turns it off.
    func setVibrateInterval(_ interval: Int?) {
        guard let interval, interval > 0 else {
            vibrateInterval = nil
            return
        }
        vibrateInterval = min(interval, Self.maxVibrateInterval)
    }

    func increment() {
        guard !isCompleting else { return }

        if isFreeCount {
            freeCount += 1

            if let vibrateInterval, freeCount % vibrateInterval == 0 {
                onReachTarget()
            } else {
                AppHaptics.tap()
            }
            return
        }

        AppHaptics.tap()

        count += 1

        guard count >= target else { return }
        completeRound()
    }

    func decrement() {
        guard canDecrement else { return }
        AppHaptics.tap()

        if isFreeCount {
            freeCount -= 1
        } else {
            count -= 1
        }
    }

    func selectPhrase(_ index: Int) {
        guard !isCompleting, index != phraseIndex else { return }

        AppHaptics.selection()

        withAnimation(.easeInOut(duration: 0.22)) {
            phraseIndex = index
            count = 0
        }
    }

    func resetCurrent() {
        guard !isCompleting else { return }
        AppHaptics.tap()

        withAnimation(.easeInOut(duration: 0.2)) {
            if isFreeCount {
                freeCount = 0
            } else {
                count = 0
            }
        }
    }

    func startAgain() {
        AppHaptics.success()

        withAnimation(.easeInOut(duration: 0.25)) {
            count = 0
            freeCount = 0
            phraseIndex = 0
            isFreeCount = false
            showCompletion = false
            isCompleting = false
        }
    }

    private func completeRound() {
        isCompleting = true
        onReachTarget()

        if phraseIndex == phrases.count - 1 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.showCompletion = true
            }
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
            withAnimation(.easeInOut(duration: 0.3)) {
                self.count = 0
                self.phraseIndex += 1
                self.isCompleting = false
            }
        }
    }
}
