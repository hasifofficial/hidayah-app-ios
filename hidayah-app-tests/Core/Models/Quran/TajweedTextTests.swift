//
//  TajweedTextTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class TajweedTextTests: XCTestCase {
    private typealias Run = TajweedText.Run

    func test_init_should_leaveUnmarkedTextAsOnePlainRun() {
        // Arrange
        let markup = "لَفِى خُسْرٍ"

        // Act
        let sut = TajweedText(markup: markup)

        // Assert
        XCTAssertEqual(sut.runs, [Run(text: "لَفِى خُسْرٍ", rule: nil)])
    }

    func test_init_should_splitMarkedLettersIntoRuleRuns() {
        // Arrange
        // Al-'Asr 2, as the quran-tajweed edition marks it.
        let markup = "إِ[g[نّ]َ [h:7137[ٱ]لْإِ[f:5969[نس]َ[n[ـٰ]نَ لَفِى خُسْرٍ"

        // Act
        let sut = TajweedText(markup: markup)

        // Assert
        XCTAssertEqual(sut.runs, [
            Run(text: "إِ", rule: nil),
            Run(text: "نّ", rule: .ghunnah),
            Run(text: "َ ", rule: nil),
            Run(text: "ٱ", rule: .hamzatWasl),
            Run(text: "لْإِ", rule: nil),
            Run(text: "نس", rule: .ikhfa),
            Run(text: "َ", rule: nil),
            Run(text: "ـٰ", rule: .maddNatural),
            Run(text: "نَ لَفِى خُسْرٍ", rule: nil)
        ])
    }

    func test_init_should_colourNestedLettersWithInnermostRule() {
        // Arrange
        // Al-Baqarah 190: a silent alif inside an obligatory madd.
        let markup = "تَعْتَد[o[ُوٓ[s[اْ]\u{200C}ۚ] إِ"

        // Act
        let sut = TajweedText(markup: markup)

        // Assert
        XCTAssertEqual(sut.runs, [
            Run(text: "تَعْتَد", rule: nil),
            Run(text: "ُوٓ", rule: .maddObligatory),
            Run(text: "اْ", rule: .silent),
            Run(text: "\u{200C}ۚ", rule: .maddObligatory),
            Run(text: " إِ", rule: nil)
        ])
    }

    func test_init_should_dropBracketsThatHaveNoRule() {
        // Arrange
        // As-Sajdah 3 groups letters with a bracket that has no rule.
        let markup = "ٱفْتَرَ[ٮٰ]هُ"

        // Act
        let sut = TajweedText(markup: markup)

        // Assert
        XCTAssertEqual(sut.runs, [Run(text: "ٱفْتَرَٮٰهُ", rule: nil)])
    }

    func test_init_should_keepRuleAcrossNestedBracketWithoutRule() {
        // Arrange
        let markup = "[q[ب[ج]د]"

        // Act
        let sut = TajweedText(markup: markup)

        // Assert
        XCTAssertEqual(sut.runs, [Run(text: "بجد", rule: .qalqalah)])
    }

    func test_init_should_dropMarksOfUnknownRuleButKeepLetters() {
        // Arrange
        let markup = "أ[z:9[ب]ت"

        // Act
        let sut = TajweedText(markup: markup)

        // Assert
        XCTAssertEqual(sut.runs, [Run(text: "أبت", rule: nil)])
    }

    func test_init_should_keepUnmatchedClosingBracketAsText() {
        // Arrange
        let markup = "أ]ب"

        // Act
        let sut = TajweedText(markup: markup)

        // Assert
        XCTAssertEqual(sut.plainText, "أ]ب")
    }

    func test_plainText_should_joinRunsWithoutMarks() {
        // Arrange
        let sut = TajweedText(markup: "ا[m[لٓ][m[مٓ]")

        // Act
        let plain = sut.plainText

        // Assert
        XCTAssertEqual(plain, "الٓمٓ")
        XCTAssertEqual(sut.runs, [
            Run(text: "ا", rule: nil),
            Run(text: "لٓمٓ", rule: .maddNecessary)
        ])
    }

    func test_legendItem_should_groupUnpronouncedRulesTogether() {
        // Arrange
        let unpronounced: [TajweedRule] = [
            .hamzatWasl, .silent, .lamShamsiyyah,
            .idghamMutajanisayn, .idghamMutaqaribayn
        ]

        // Act
        let items = Set(unpronounced.map(\.legendItem))

        // Assert
        XCTAssertEqual(items, [.notPronounced])
    }

    func test_legendItem_should_coverEveryRowButHeavyLetters() {
        // Arrange
        let rules = TajweedRule.allCases

        // Act
        let items = Set(rules.map(\.legendItem))

        // Assert
        XCTAssertEqual(items, Set(TajweedLegendItem.items(includingHeavyLetters: false)))
    }

    func test_legendItems_should_offerHeavyLettersOnlyWhenAsked() {
        // Arrange & Act
        let list = TajweedLegendItem.items(includingHeavyLetters: false)
        let mushaf = TajweedLegendItem.items(includingHeavyLetters: true)

        // Assert
        XCTAssertFalse(list.contains(.heavyLetters))
        XCTAssertEqual(mushaf, TajweedLegendItem.allCases)
    }

    func test_swatch_should_shareTheMushafGreenForEveryGhunnah() {
        // Arrange
        let nasal: [TajweedLegendItem] = [
            .ghunnah, .ikhfa, .ikhfaShafawi, .idghamWithGhunnah,
            .idghamShafawi, .iqlab
        ]

        // Act
        let swatches = Set(nasal.map(\.swatch))

        // Assert
        XCTAssertEqual(swatches, [.ghunnah])
    }

    func test_swatch_should_keepEachMaddApart() {
        // Arrange
        let madd: [TajweedLegendItem] = [
            .maddNecessary, .maddObligatory, .maddPermissible, .maddNatural
        ]

        // Act
        let swatches = madd.map(\.swatch)

        // Assert
        XCTAssertEqual(swatches, [.maddNecessary, .maddObligatory, .maddPermissible, .maddNatural])
    }

    func test_colorRuns_should_greyOnlyTheMergedTanweenInIdghamWithoutGhunnah() {
        // Arrange
        let sut = TajweedText(markup: "قَيِّ[u:7946[مًا ل]ِّيُ")

        // Act
        let runs = sut.colorRuns

        // Assert
        XCTAssertEqual(runs, [
            .init(text: "قَيِّم", swatch: nil),
            .init(text: "\u{064B}", swatch: .notPronounced),
            .init(text: "ا لِّيُ", swatch: nil)
        ])
    }

    func test_colorRuns_should_greenTheLetterMergedIntoWithGhunnah() {
        // Arrange
        let sut = TajweedText(markup: "مَ[a:1[ن ي]َقُولُ")

        // Act
        let runs = sut.colorRuns

        // Assert
        XCTAssertEqual(runs, [
            .init(text: "مَ", swatch: nil),
            .init(text: "ن", swatch: .notPronounced),
            .init(text: " ", swatch: nil),
            .init(text: "ي", swatch: .ghunnah),
            .init(text: "َقُولُ", swatch: nil)
        ])
    }

    func test_colorRuns_should_greenOnlyTheHiddenNoonInIkhfa() {
        // Arrange
        let sut = TajweedText(markup: "أَ[f:1[نز]َلَ")

        // Act
        let runs = sut.colorRuns

        // Assert
        XCTAssertEqual(runs, [
            .init(text: "أَ", swatch: nil),
            .init(text: "ن", swatch: .ghunnah),
            .init(text: "زَلَ", swatch: nil)
        ])
    }

    func test_colorRuns_should_greenIqlabsSmallMeem() {
        // Arrange
        let sut = TajweedText(markup: "مِ[i:1[نۢ ب]َعْدِ")

        // Act
        let runs = sut.colorRuns

        // Assert
        XCTAssertEqual(runs, [
            .init(text: "مِ", swatch: nil),
            .init(text: "ن", swatch: .notPronounced),
            .init(text: "\u{06E2}", swatch: .ghunnah),
            .init(text: " بَعْدِ", swatch: nil)
        ])
    }

    func test_colorRuns_should_colourSingleLetterRulesWhole() {
        // Arrange
        let sut = TajweedText(markup: "أَ[g[نّ]َ")

        // Act
        let runs = sut.colorRuns

        // Assert
        XCTAssertEqual(runs, [
            .init(text: "أَ", swatch: nil),
            .init(text: "نّ", swatch: .ghunnah),
            .init(text: "َ", swatch: nil)
        ])
    }
}
