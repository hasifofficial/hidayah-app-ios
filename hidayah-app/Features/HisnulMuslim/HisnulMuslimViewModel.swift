//
//  HisnulMuslimViewModel.swift
//  hidayah-app
//

import Foundation
import Observation

/// The Hisnul Muslim chapters, read once and shared by the chapter list and
/// the chapter reader.
@MainActor
@Observable
final class HisnulMuslimViewModel {
    private(set) var chapters: [HisnChapter] = []
    private(set) var isLoaded = false
    private(set) var loadError: HisnLoadError?
    var searchText = ""
    /// The translation shown, kept between launches.
    private(set) var language: HisnLanguage
    /// Bookmarked du'as, most recently bookmarked first.
    private(set) var bookmarks: [HisnBookmark] = []
    /// The du'a the chapter reader scrolls to when it opens, set when a
    /// bookmark is tapped. The reader clears it once it has scrolled.
    var focusedDuaID: Int?

    @ObservationIgnored
    private let loader: HisnLoading

    @ObservationIgnored
    private let store: UserDefaults?

    @ObservationIgnored
    private let bookmarkStore: HidayahStore

    init(
        loader: HisnLoading = BundleHisnLoader(),
        store: UserDefaults? = Storage.userDefaults,
        bookmarkStore: HidayahStore = .shared,
        defaultLanguage: @autoclosure () -> HisnLanguage = .app()
    ) {
        self.loader = loader
        self.store = store
        self.bookmarkStore = bookmarkStore
        language = HisnLanguage.saved(in: store, fallback: defaultLanguage())
    }

    /// Switches the translation, saves the choice and reads the chapters
    /// again in it.
    func setLanguage(_ language: HisnLanguage) {
        guard language != self.language else { return }
        self.language = language
        language.save(to: store)
        guard isLoaded || loadError != nil else { return }
        loadError = nil
        load()
    }

    func loadIfNeeded() {
        guard !isLoaded, loadError == nil else { return }
        load()
    }

    func retry() {
        loadError = nil
        load()
    }

    func chapter(id: Int) -> HisnChapter? {
        chapters.first { $0.id == id }
    }

    /// The chapters whose number, title or du'a translations match the
    /// search, ignoring case and diacritics; every chapter when the search
    /// is blank.
    var filteredChapters: [HisnChapter] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return chapters }

        if let number = Int(query) {
            return chapters.filter { $0.id == number }
        }

        return chapters.filter { $0.matches(query) }
    }

    // MARK: - Bookmarks

    func isBookmarked(_ dua: HisnDua) -> Bool {
        bookmarks.contains { $0.duaID == dua.id }
    }

    func toggleBookmark(_ dua: HisnDua, in chapter: HisnChapter) {
        bookmarks = bookmarkStore.toggleHisnBookmark(
            HisnBookmark(duaID: dua.id, chapterID: chapter.id)
        )
    }

    /// The bookmarks found in the loaded book, newest first. A bookmark whose
    /// du'a is no longer in the book is left out.
    var bookmarkedDuas: [HisnBookmarkedDua] {
        bookmarks.compactMap { bookmark in
            guard let chapter = chapter(id: bookmark.chapterID),
                  let index = chapter.duas.firstIndex(where: { $0.id == bookmark.duaID })
            else { return nil }
            return HisnBookmarkedDua(chapter: chapter, dua: chapter.duas[index], number: index + 1)
        }
    }

    func shareText(for dua: HisnDua, in chapter: HisnChapter) -> String {
        var reference = "Hisnul Muslim · \(chapter.title)"
        if !dua.reference.isEmpty {
            reference += " · \(dua.reference)"
        }

        return "\(dua.arabic)\n\(dua.translation) [\(reference)]\n\nShared from Hidayah App\nhidayahapp://inAppDeeplink/hisn/\(chapter.id)"
    }

    private func load() {
        do {
            chapters = try loader.chapters(in: language)
            bookmarks = bookmarkStore.hisnBookmarks()
            isLoaded = true
            loadError = nil
        } catch let error as HisnLoadError {
            chapters = []
            isLoaded = false
            loadError = error
        } catch {
            chapters = []
            isLoaded = false
            loadError = .corrupt
        }
    }
}
