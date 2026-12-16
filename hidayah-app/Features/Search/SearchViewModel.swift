//
//  SearchViewModel.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation
import Observation

struct SearchBookmark: Identifiable {
    let surah: SurahListResponse
    let bookmark: SurahBookmark

    var id: String {
        "\(surah.number ?? 0)-\(bookmark.numberInSurah)"
    }
}

@MainActor
@Observable
final class SearchViewModel {
    var keyword: String = ""
    var isLoading = false
    var surahList: [SurahListResponse] = []
    var filteredSurahList: [SurahListResponse] = []
    var bookmarkedSurahs: [SearchBookmark] = []
    var filteredBookmarkedSurahs: [SearchBookmark] = []
    var notes: [QuranNoteItem] = []
    var filteredNotes: [QuranNoteItem] = []
    /// Matching entries of the Al-Mathurat session for the current time of
    /// day, the one the Mathurat tab shows.
    var filteredMathurat: [MathuratEntry] = []
    /// Hisnul Muslim chapters whose title matches, in English or Arabic.
    var filteredHisn: [HisnChapter] = []

    @ObservationIgnored
    var onSelectSurah: ((SurahListResponse) -> Void)?

    @ObservationIgnored
    var onSelectBookmark: ((SearchBookmark) -> Void)?

    @ObservationIgnored
    var onSelectNote: ((QuranNoteItem) -> Void)?

    @ObservationIgnored
    var onSelectMathurat: ((MathuratEntry) -> Void)?

    @ObservationIgnored
    var onSelectHisn: ((HisnChapter) -> Void)?

    @ObservationIgnored
    var onError: ((String) -> Void)?

    @ObservationIgnored
    private let surahService: SurahService

    @ObservationIgnored
    private let catalog: SurahCatalog

    @ObservationIgnored
    private let store: HidayahStore

    @ObservationIgnored
    private let mathuratLoader: MathuratLoading

    @ObservationIgnored
    private let hisnLoader: HisnLoading

    /// The translation Hisnul Muslim is shown in, read on each search so
    /// a change made in Hisnul Muslim applies here too.
    @ObservationIgnored
    private let hisnLanguage: () -> HisnLanguage

    /// The Al-Mathurat edition and translation chosen, read on each
    /// search so a change made in Al-Mathurat applies here too.
    @ObservationIgnored
    private let mathuratEdition: () -> MathuratEdition

    @ObservationIgnored
    private let mathuratLanguage: () -> MathuratLanguage

    @ObservationIgnored
    private let now: () -> Date

    @ObservationIgnored
    private let calendar: Calendar

    @ObservationIgnored
    private let prayers: () -> PrayerSchedule?

    @ObservationIgnored
    private var mathuratEntries: [String: [MathuratEntry]] = [:]

    /// Read on the first search in each language.
    @ObservationIgnored
    private var hisnChapters: [HisnLanguage: [HisnChapter]] = [:]

    @ObservationIgnored
    private var hasLoaded = false

    init(
        surahService: SurahService,
        catalog: SurahCatalog = .shared,
        store: HidayahStore = .shared,
        mathuratLoader: MathuratLoading = BundleMathuratLoader(),
        hisnLoader: HisnLoading = BundleHisnLoader(),
        hisnLanguage: @escaping () -> HisnLanguage = { HisnLanguage.saved() },
        mathuratEdition: @escaping () -> MathuratEdition = { MathuratEdition.saved() },
        mathuratLanguage: @escaping () -> MathuratLanguage = { MathuratLanguage.saved() },
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .current,
        prayers: @escaping () -> PrayerSchedule? = { nil }
    ) {
        self.surahService = surahService
        self.catalog = catalog
        self.store = store
        self.mathuratLoader = mathuratLoader
        self.hisnLoader = hisnLoader
        self.hisnLanguage = hisnLanguage
        self.mathuratEdition = mathuratEdition
        self.mathuratLanguage = mathuratLanguage
        self.now = now
        self.calendar = calendar
        self.prayers = prayers
    }

    func loadIfNeeded() {
        if hasLoaded {
            refreshBookmarks()
            return
        }

        if catalog.isLoaded,
           !catalog.surahs.isEmpty {
            surahList = catalog.surahs
            hasLoaded = true
            refreshBookmarks()
            return
        }

        load()
    }

    func load() {
        guard !isLoading else { return }

        isLoading = true

        Task { @MainActor [weak self] in
            guard let self else { return }

            do {
                let list = try await self.surahService.getSurahList()
                self.isLoading = false

                let surahs = list.data ?? []
                self.surahList = surahs
                catalog.store(surahs)
                self.hasLoaded = true
                self.refreshBookmarks()
            } catch {
                self.isLoading = false
                self.onError?(
                    (error as? RequestError)?.message
                        ?? error.localizedDescription
                )
            }
        }
    }

    func refreshBookmarks() {
        notes = QuranNoteItem.make(notes: store.quranNotes(), surahs: surahList)

        guard !surahList.isEmpty else {
            bookmarkedSurahs = []
            applyFilter()
            return
        }

        let bookmarks = store.bookmarks()

        bookmarkedSurahs = bookmarks
            .sorted {
                if $0.surahNumber == $1.surahNumber {
                    return $0.numberInSurah < $1.numberInSurah
                }
                return $0.surahNumber < $1.surahNumber
            }
            .compactMap { bookmark in
                guard let surah = surahList.first(where: {
                    $0.number == bookmark.surahNumber
                }) else {
                    return nil
                }

                return SearchBookmark(
                    surah: surah,
                    bookmark: bookmark
                )
            }

        applyFilter()
    }

    func updateKeyword(_ keyword: String) {
        self.keyword = keyword
        applyFilter()
    }

    private func applyFilter() {
        let query = keyword.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !query.isEmpty else {
            filteredSurahList = []
            filteredBookmarkedSurahs = []
            filteredNotes = []
            filteredMathurat = []
            filteredHisn = []
            return
        }

        let lowercasedQuery = query.lowercased()

        filteredSurahList = surahList.filter {
            $0.englishName?.lowercased().contains(lowercasedQuery) ?? false
        }
        filteredBookmarkedSurahs = bookmarkedSurahs.filter {
            $0.surah.englishName?.lowercased().contains(lowercasedQuery) ?? false
        }
        filteredNotes = notes.filter { $0.matches(query) }
        filteredMathurat = currentMathuratEntries().filter {
            $0.title?.localizedStandardContains(query) ?? false
        }
        filteredHisn = allHisnChapters().filter { $0.titleMatches(query) }
    }

    /// The bundled chapters in the chosen translation, read once per
    /// language. A load failure is logged by the loader and just leaves the
    /// section empty.
    private func allHisnChapters() -> [HisnChapter] {
        let language = hisnLanguage()
        if let chapters = hisnChapters[language] {
            return chapters
        }

        let chapters = (try? hisnLoader.chapters(in: language)) ?? []
        hisnChapters[language] = chapters
        return chapters
    }

    /// The bundled entries of the chosen edition for the current time of
    /// day. A load failure is logged by the loader and just leaves the
    /// section empty.
    private func currentMathuratEntries() -> [MathuratEntry] {
        let time = MathuratTime.current(at: now(), prayers: prayers(), calendar: calendar)
        let edition = mathuratEdition()
        let language = mathuratLanguage()
        let key = "\(edition.rawValue)-\(language.rawValue)-\(time.rawValue)"
        if let entries = mathuratEntries[key] {
            return entries
        }

        let entries = (try? mathuratLoader.entries(
            for: time,
            edition: edition,
            language: language
        )) ?? []
        mathuratEntries[key] = entries
        return entries
    }
}
