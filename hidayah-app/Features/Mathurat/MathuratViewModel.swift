//
//  MathuratViewModel.swift
//  hidayah-app
//

import Foundation
import Observation

@MainActor
@Observable
final class MathuratViewModel {
    private(set) var time: MathuratTime
    private(set) var edition: MathuratEdition
    /// The translation shown.
    private(set) var language: MathuratLanguage
    private(set) var entries: [MathuratEntry] = []
    private(set) var isLoaded = false
    private(set) var loadError: MathuratLoadError?

    @ObservationIgnored
    private let loader: MathuratLoading

    @ObservationIgnored
    private let now: () -> Date

    @ObservationIgnored
    private let calendar: Calendar

    /// The reader's prayer times, which set when morning and evening start.
    @ObservationIgnored
    private let prayers: () -> PrayerSchedule?

    @ObservationIgnored
    private let store: UserDefaults?

    /// One session of one edition: progress is kept apart for each.
    private struct Session: Hashable {
        let edition: MathuratEdition
        let time: MathuratTime
    }

    private struct LoadKey: Hashable {
        let session: Session
        let language: MathuratLanguage
    }

    @ObservationIgnored
    private var loaded: [LoadKey: [MathuratEntry]] = [:]

    /// Counts per session and entry id. Kept in memory only, so switching
    /// from morning to evening, or to the other edition, keeps the progress
    /// for the day.
    private var counts: [Session: [Int: Int]] = [:]

    /// How far down each session is scrolled, from 0 to 1.
    private var readFractions: [Session: Double] = [:]

    private var session: Session {
        Session(edition: edition, time: time)
    }

    init(
        loader: MathuratLoading = BundleMathuratLoader(),
        store: UserDefaults? = Storage.userDefaults,
        defaultLanguage: @autoclosure () -> MathuratLanguage = .english,
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .current,
        prayers: @escaping () -> PrayerSchedule? = { nil }
    ) {
        self.loader = loader
        self.store = store
        self.now = now
        self.calendar = calendar
        self.prayers = prayers
        time = MathuratTime.current(at: now(), prayers: prayers(), calendar: calendar)
        edition = MathuratEdition.saved(in: store)
        language = MathuratLanguage.saved(in: store, fallback: defaultLanguage())
    }

    /// Switches to `edition`, keeping each edition's progress apart.
    func setEdition(_ edition: MathuratEdition) {
        guard edition != self.edition else { return }
        self.edition = edition
        edition.save(to: store)
        reloadIfStarted()
    }

    func setLanguage(_ language: MathuratLanguage) {
        guard language != self.language else { return }
        self.language = language
        language.save(to: store)
        reloadIfStarted()
    }

    /// Seconds until the time of day next changes, so the view can switch
    /// on its own while open.
    var secondsUntilTimeChange: TimeInterval {
        let next = MathuratTime.nextChange(after: now(), prayers: prayers(), calendar: calendar)
        return max(next.timeIntervalSince(now()), 1)
    }

    func loadIfNeeded() {
        guard !isLoaded, loadError == nil else { return }
        load()
    }

    func retry() {
        loadError = nil
        load()
    }

    /// Re-reads the clock and switches between morning and evening when the
    /// time of day has changed.
    func refreshTime() {
        let current = MathuratTime.current(at: now(), prayers: prayers(), calendar: calendar)
        guard current != time else { return }
        time = current
        load()
    }

    /// Shows the new edition or language at once when the screen has been
    /// opened; otherwise the first `loadIfNeeded` reads it.
    private func reloadIfStarted() {
        guard isLoaded || loadError != nil else { return }
        loadError = nil
        load()
    }

    func count(for entry: MathuratEntry) -> Int {
        counts[session]?[entry.id] ?? 0
    }

    func isComplete(_ entry: MathuratEntry) -> Bool {
        count(for: entry) >= entry.repeatCount
    }

    /// Counts one recitation. Tapping a finished entry starts it again from
    /// zero.
    func increment(_ entry: MathuratEntry) {
        let current = count(for: entry)
        guard current < entry.repeatCount else {
            counts[session, default: [:]][entry.id] = 0
            AppHaptics.tap()
            return
        }

        counts[session, default: [:]][entry.id] = current + 1

        if current + 1 == entry.repeatCount {
            AppHaptics.success()
        } else {
            AppHaptics.tap()
        }
    }

    /// Records how far down the current session is scrolled. It follows the
    /// scroll position both ways, so scrolling back up lowers it.
    func updateReadFraction(_ fraction: Double) {
        guard isLoaded else { return }
        readFractions[session] = min(max(fraction, 0), 1)
    }

    /// How far down the current session is scrolled, from 0 to 1.
    var progress: Double {
        readFractions[session] ?? 0
    }

    var progressPercent: Int {
        Int((progress * 100).rounded())
    }

    private func load() {
        let key = LoadKey(session: session, language: language)
        if let cached = loaded[key] {
            entries = cached
            isLoaded = true
            loadError = nil
            return
        }

        do {
            let result = try loader.entries(
                for: time,
                edition: edition,
                language: language
            )
            loaded[key] = result
            entries = result
            isLoaded = true
            loadError = nil
        } catch let error as MathuratLoadError {
            entries = []
            isLoaded = false
            loadError = error
        } catch {
            entries = []
            isLoaded = false
            loadError = .corrupt
        }
    }

    func shareText(for entry: MathuratEntry) -> String {
        let book = edition == .kubra ? "Al-Mathurat Kubra" : "Al-Mathurat"
        let reference = entry.title.map { "\(book) · \($0)" } ?? book
        // Sughra keeps the link it has always had, so old shares still work.
        let path = edition == .kubra ? "kubra/\(entry.order)" : "\(entry.order)"

        return "\(entry.arabic)\n\(entry.translation) [\(reference)]\n\nShared from Hidayah App\nhidayahapp://inAppDeeplink/mathurat/\(path)"
    }
}
