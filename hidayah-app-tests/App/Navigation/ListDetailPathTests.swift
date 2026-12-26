//
//  ListDetailPathTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class ListDetailPathTests: XCTestCase {
    private let kahf = AppRoute.surahDetail(surahNumber: 18, title: "Al-Kahf", bookmarkedAyah: nil)
    private let mulk = AppRoute.surahDetail(surahNumber: 67, title: "Al-Mulk", bookmarkedAyah: nil)

    func test_init_should_splitListsFromDetail() {
        // Arrange
        let path: [AppRoute] = [.explore, .quranList, .bookmarkList, kahf]

        // Act
        let split = ListDetailPath(path)

        // Assert
        XCTAssertEqual(split?.before, [.explore])
        XCTAssertEqual(split?.root, .quranList)
        XCTAssertEqual(split?.lists, [.bookmarkList])
        XCTAssertEqual(split?.detail, [kahf])
        XCTAssertEqual(split?.path, path)
    }

    func test_init_should_beNil_when_pathIsNotOnAList() {
        // Arrange
        let paths: [[AppRoute]] = [[], [.explore], [kahf], [.mathurat], [.explore, .qibla]]

        // Act
        let splits = paths.map { ListDetailPath($0) }

        // Assert
        XCTAssertTrue(splits.allSatisfy { $0 == nil })
    }

    func test_push_should_replaceOpenSurah_when_chosenFromListBesideIt() {
        // Arrange
        let router = AppRouter()
        router.openReading([.quranList, kahf])

        // Act
        router.push(mulk)

        // Assert
        XCTAssertEqual(router.readingPath, [.quranList, mulk])
    }

    func test_push_should_keepSurahOpen_when_openingAnotherList() {
        // Arrange
        let router = AppRouter()
        router.openReading([.quranList, kahf])

        // Act
        router.push(.bookmarkList)

        // Assert
        XCTAssertEqual(router.readingPath, [.quranList, .bookmarkList, kahf])
    }
}
