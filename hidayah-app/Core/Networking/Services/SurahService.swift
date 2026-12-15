//
//  SurahService.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation

protocol SurahServiceable: Sendable {
    func getSurahEdition() async throws -> Edition
    func getSurahList() async throws -> SurahList
    func getSurahDetail(
        surahNo: Int,
        recitationId: String,
        translationId: String,
        includeTajweed: Bool
    ) async throws -> Surah
    func getSurahRecitation(surahNo: Int, recitationId: String) async throws -> Surah
}

final class SurahService: SurahServiceable {
    private let apiClientService: APIClientService

    init(
        apiClientService: APIClientService
    ) {
        self.apiClientService = apiClientService
    }

    func getSurahEdition() async throws -> Edition {
        try await apiClientService.request(
            endpoint: SurahEndpoints.getSurahEdition,
            type: Edition.self
        )
    }

    func getSurahList() async throws -> SurahList {
        try await apiClientService.request(
            endpoint: SurahEndpoints.getSurahList,
            type: SurahList.self
        )
    }

    func getSurahDetail(
        surahNo: Int,
        recitationId: String,
        translationId: String,
        includeTajweed: Bool = false
    ) async throws -> Surah {
        try await apiClientService.request(
            endpoint: SurahEndpoints.getSurahDetail(
                surahNo: surahNo,
                recitationId: recitationId,
                translationId: translationId,
                includeTajweed: includeTajweed
            ),
            type: Surah.self
        )
    }

    func getSurahRecitation(surahNo: Int, recitationId: String) async throws -> Surah {
        try await apiClientService.request(
            endpoint: SurahEndpoints.getSurahRecitation(
                surahNo: surahNo,
                recitationId: recitationId
            ),
            type: Surah.self
        )
    }
}

@MainActor
final class SurahCatalog {
    static let shared = SurahCatalog(
        cacheURL: FileManager.default.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        ).first?.appendingPathComponent(
            AppEnvironment.isRunningUnitTests
                ? "surah-catalog-tests.json"
                : "surah-catalog.json"
        )
    )

    private(set) var surahs: [SurahListResponse] = []
    private(set) var isLoaded = false

    private let cacheURL: URL?

    init(cacheURL: URL?) {
        self.cacheURL = cacheURL
        loadFromDisk()
    }

    func store(_ surahs: [SurahListResponse]) {
        self.surahs = surahs
        isLoaded = !surahs.isEmpty

        guard let cacheURL,
              let data = try? JSONEncoder().encode(surahs) else {
            return
        }
        try? data.write(to: cacheURL, options: .atomic)
    }

    private func loadFromDisk() {
        guard let cacheURL,
              let data = try? Data(contentsOf: cacheURL),
              let cached = try? JSONDecoder().decode(
                [SurahListResponse].self,
                from: data
              ) else {
            return
        }
        surahs = cached
        isLoaded = !cached.isEmpty
    }
}
