//
//  SurahListViewModel.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation
import Observation

/// The last-read position with the surah it is in.
struct LastReadSurah {
    let surah: SurahListResponse
    let position: QuranLastRead
}

@MainActor
@Observable
final class SurahListViewModel {
    private(set) var surahs: [SurahListResponse] = []
    private(set) var isLoading = true
    /// Where the reader last stopped, once the surah list is known.
    private(set) var lastRead: LastReadSurah?

    @ObservationIgnored
    var onSelect: ((SurahListResponse) -> Void)?

    @ObservationIgnored
    var onError: ((String) -> Void)?

    @ObservationIgnored
    private let surahService: SurahService

    @ObservationIgnored
    private let catalog: SurahCatalog

    @ObservationIgnored
    private let store: HidayahStore

    @ObservationIgnored
    private var hasLoaded = false

    init(
        surahService: SurahService,
        catalog: SurahCatalog = .shared,
        store: HidayahStore = .shared
    ) {
        self.surahService = surahService
        self.catalog = catalog
        self.store = store
    }

    /// Re-reads the last-read position, which the reader moves along.
    func refreshLastRead() {
        guard let position = store.quranLastRead(),
              let surah = surahs.first(where: { $0.number == position.surahNumber }) else {
            lastRead = nil
            return
        }
        lastRead = LastReadSurah(surah: surah, position: position)
    }

    func loadIfNeeded() {
        guard !hasLoaded else { return }

        hasLoaded = true

        if catalog.isLoaded,
           !catalog.surahs.isEmpty {
            surahs = catalog.surahs
            isLoading = false
            refreshLastRead()
            return
        }

        Task { [weak self] in
            await self?.load()
        }
    }

    @MainActor
    func load() async {
        isLoading = true

        do {
            let list = try await surahService.getSurahList()
            isLoading = false

            let surahs = list.data ?? []
            self.surahs = surahs
            catalog.store(surahs)
            refreshLastRead()
        } catch {
            isLoading = false

            if catalog.isLoaded {
                surahs = catalog.surahs
            } else {
                surahs = []
            }
            refreshLastRead()
            onError?(
                (error as? RequestError)?.message
                    ?? error.localizedDescription
            )
        }
    }

    func refresh() async {
        await load()
    }
}
