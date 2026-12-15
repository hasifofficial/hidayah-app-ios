//
//  ReadingSettingsViewTests.swift
//  hidayah-app-tests
//
//  ReadingSettingsView and SelectionView, presented as sheets so
//  their dismiss actions can be observed.
//

import SwiftUI
import XCTest
@testable import hidayah_app

@MainActor
private final class SheetState: ObservableObject {
    @Published var isPresented = true
}

private struct SheetHarness<Sheet: View>: View {
    @ObservedObject var state: SheetState
    let sheet: () -> Sheet

    var body: some View {
        Color.clear
            .sheet(isPresented: $state.isPresented) {
                sheet()
            }
    }
}

@MainActor
final class ReadingSettingsViewTests: ViewsTestCase {
    override func setUp() {
        super.setUp()
        resetStorage()
        StubURLProtocol.reset()
    }

    private func present<Sheet: View>(
        _ state: SheetState,
        @ViewBuilder _ sheet: @escaping () -> Sheet
    ) -> ViewHost<SheetHarness<Sheet>> {

        let host = sceneHost(
            SheetHarness(state: state, sheet: sheet),
            size: CGSize(width: 402, height: 874)
        )
        host.pump(0.8)
        return host
    }

    func test_quranReadingSettingsView_should_showPreviewAndDefaults() {
        // Arrange
        let state = SheetState()

        // Act
        let host = present(state) { ReadingSettingsView(book: .quran) }

        // Assert
        XCTAssertTrue(host.contains("Reading Settings"))
        XCTAssertTrue(host.contains("Preview"))
        XCTAssertTrue(host.contains("Indeed, mankind is in loss."))
        XCTAssertFalse(host.contains("By time,"))
        XCTAssertFalse(host.contains("وَٱلْعَصْرِ"))
        XCTAssertTrue(host.contains("22 pt"))
        XCTAssertTrue(host.contains("Show Translation"))
    }

    func test_quranReadingSettingsView_should_hidePreviewTranslationWhenToggledOff() {
        // Arrange
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }

        // Act
        host.toggleSwitch()
        host.pump(0.3)

        // Assert
        XCTAssertEqual(Storage.load(key: .quranShowTranslation) as? Bool, false)
        XCTAssertFalse(host.contains("Indeed, mankind is in loss."))
    }

    func test_quranReadingSettingsView_should_hidePreviewNote_when_notesToggledOff() {
        // Arrange
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }
        let before = host.contains("A reminder to stay patient.")

        // Act
        host.toggleSwitch(at: 1)
        host.pump(0.3)

        // Assert
        XCTAssertTrue(before)
        XCTAssertTrue(host.contains("Show Notes"))
        XCTAssertEqual(Storage.load(key: .quranShowNotes) as? Bool, false)
        XCTAssertFalse(host.contains("A reminder to stay patient."))
    }

    func test_quranReadingSettingsView_should_changeFontSizeWithSlider() {
        // Arrange
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }

        // Act
        host.slide(toFraction: 7.0 / 44.0)
        host.pump(0.3)

        // Assert
        XCTAssertEqual(Storage.load(key: .quranArabicFontSize) as? Double, 23)
        XCTAssertTrue(host.contains("23 pt"))
    }

    func test_quranReadingSettingsView_should_offerLargePrint() {
        // Arrange
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }

        // Act
        host.slide(toFraction: 1)
        host.pump(0.3)

        // Assert
        XCTAssertEqual(Storage.load(key: .quranArabicFontSize) as? Double, 60)
        XCTAssertTrue(host.contains("60 pt"))
    }

    func test_quranReadingSettingsView_should_resetToDefaults() {
        // Arrange
        Storage.save(.quranArabicFontSize, 30.0)
        Storage.save(.quranShowTranslation, false)
        Storage.save(.quranShowNotes, false)
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }
        let before = host.contains("30 pt")

        // Act
        host.tap("Reset")
        host.pump(0.3)

        // Assert
        XCTAssertTrue(before)
        XCTAssertTrue(host.contains("22 pt"))
        XCTAssertTrue(host.contains("Indeed, mankind is in loss."))
        XCTAssertEqual(Storage.load(key: .quranShowTranslation) as? Bool, true)
        XCTAssertEqual(Storage.load(key: .quranShowNotes) as? Bool, true)
    }

    func test_mathuratReadingSettingsView_should_hideQuranOnlyOptions() {
        // Arrange
        let state = SheetState()

        // Act
        let host = present(state) { ReadingSettingsView(book: .mathurat) }

        // Assert
        XCTAssertFalse(host.contains("Reading Mode"))
        XCTAssertFalse(host.contains("Show Notes"))
        XCTAssertFalse(host.contains("A reminder to stay patient."))
        XCTAssertTrue(host.contains("Preview"))
        XCTAssertTrue(host.contains("Show Translation"))
    }

    func test_mathuratReadingSettingsView_should_saveOwnFontSize_when_slid() {
        // Arrange
        Storage.save(.quranArabicFontSize, 30.0)
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .mathurat) }

        // Act
        host.slide(toFraction: 7.0 / 44.0)
        host.pump(0.3)

        // Assert
        XCTAssertEqual(Storage.load(key: .mathuratArabicFontSize) as? Double, 23)
        XCTAssertEqual(Storage.load(key: .quranArabicFontSize) as? Double, 30)
    }

    func test_hisnReadingSettingsView_should_saveOwnTranslationSwitch_when_toggled() {
        // Arrange
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .hisn) }

        // Act
        host.toggleSwitch()
        host.pump(0.3)

        // Assert
        XCTAssertEqual(Storage.load(key: .hisnShowTranslation) as? Bool, false)
        XCTAssertNil(Storage.load(key: .quranShowTranslation))
        XCTAssertNil(Storage.load(key: .mathuratShowTranslation))
    }

    func test_hisnReadingSettingsView_should_resetOnlyItsOwnSettings() {
        // Arrange
        Storage.save(.hisnArabicFontSize, 40.0)
        Storage.save(.quranArabicFontSize, 30.0)
        Storage.save(.quranShowNotes, false)
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .hisn) }

        // Act
        host.tap("Reset")
        host.pump(0.3)

        // Assert
        XCTAssertEqual(Storage.load(key: .hisnArabicFontSize) as? Double, 22)
        XCTAssertEqual(Storage.load(key: .quranArabicFontSize) as? Double, 30)
        XCTAssertEqual(Storage.load(key: .quranShowNotes) as? Bool, false)
    }

    func test_quranReadingSettingsView_should_saveMushafMode_when_chosen() {
        // Arrange
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }
        let showedPicker = host.contains("Reading Mode")

        // Act
        // Accessibility activation doesn't pick a segment on every iOS
        // version, so select it on the control the picker is drawn with.
        let control = host.firstView(of: UISegmentedControl.self)
        control?.selectedSegmentIndex = 1
        control?.sendActions(for: .valueChanged)
        host.pump(0.3)

        // Assert
        XCTAssertTrue(showedPicker)
        XCTAssertEqual(Storage.load(key: .quranReadingMode) as? String, "mushaf")
        XCTAssertTrue(host.contains("Mushaf pages are shown as printed"))
        XCTAssertFalse(host.contains("Preview"))
    }

    func test_quranReadingSettingsView_should_saveOnePage_when_chosenForWideScreens() {
        // Arrange
        Storage.save(.quranReadingMode, "mushaf")
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }
        let showedChoice = host.contains("On Wide Screens")

        // Act
        let controls = host.allViews(of: UISegmentedControl.self)
        controls.last?.selectedSegmentIndex = 1
        controls.last?.sendActions(for: .valueChanged)
        host.pump(0.3)

        // Assert
        XCTAssertTrue(showedChoice)
        XCTAssertEqual(Storage.load(key: .mushafShowsSpread) as? Bool, false)
    }

    func test_quranReadingSettingsView_should_saveScroll_when_chosenForPageTurning() {
        // Arrange
        Storage.save(.quranReadingMode, "mushaf")
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }
        let showedChoice = host.contains("Page Turning")

        // Act
        let pageTurning = host.allViews(of: UISegmentedControl.self).first {
            $0.titleForSegment(at: 0) == "Swipe"
        }
        guard let pageTurning else {
            return XCTFail("No page turning picker")
        }
        pageTurning.selectedSegmentIndex = 1
        pageTurning.sendActions(for: .valueChanged)
        host.pump(0.3)

        // Assert
        XCTAssertTrue(showedChoice)
        XCTAssertEqual(Storage.load(key: .mushafScrollsVertically) as? Bool, true)
    }

    func test_quranReadingSettingsView_should_hideWideScreenChoice_inListMode() {
        // Arrange
        let state = SheetState()

        // Act
        let host = present(state) { ReadingSettingsView(book: .quran) }

        // Assert
        XCTAssertFalse(host.contains("On Wide Screens"))
    }

    func test_quranReadingSettingsView_should_resetModeToList() {
        // Arrange
        Storage.save(.quranReadingMode, "mushaf")
        Storage.save(.mushafShowsSpread, false)
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }

        // Act
        host.tap("Reset")
        host.pump(0.3)

        // Assert
        XCTAssertEqual(Storage.load(key: .quranReadingMode) as? String, "list")
        XCTAssertEqual(Storage.load(key: .mushafShowsSpread) as? Bool, true)
        XCTAssertTrue(host.contains("Preview"))
    }

    func test_mathuratReadingSettingsView_should_ignoreQuranMushafMode() {
        // Arrange
        Storage.save(.quranReadingMode, "mushaf")
        let state = SheetState()

        // Act
        let host = present(state) { ReadingSettingsView(book: .mathurat) }

        // Assert
        XCTAssertTrue(host.contains("Preview"))
        XCTAssertFalse(host.contains("Mushaf pages are shown as printed"))
    }

    func test_mathuratReadingSettingsView_should_hideTajweedOption() {
        // Arrange
        let state = SheetState()

        // Act
        let host = present(state) { ReadingSettingsView(book: .mathurat) }

        // Assert
        XCTAssertFalse(host.contains("Tajweed Colors"))
    }

    func test_quranReadingSettingsView_should_showTajweedKey_byDefault() {
        // Arrange
        let state = SheetState()

        // Act
        let host = present(state) { ReadingSettingsView(book: .quran) }

        // Assert
        XCTAssertTrue(host.contains("Qalqalah"), "tajweed colours are on by default")
    }

    func test_quranReadingSettingsView_should_saveTajweedAndShowKey_when_turnedOn() {
        // Arrange
        Storage.save(.quranShowTajweed, false)
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }
        let showedOption = host.contains("Tajweed Colors")
        let showedKeyBefore = host.contains("Qalqalah")

        // Act
        host.toggleSwitch(at: 2)
        host.pump(0.3)

        // Assert
        XCTAssertTrue(showedOption)
        XCTAssertFalse(showedKeyBefore)
        XCTAssertEqual(Storage.load(key: .quranShowTajweed) as? Bool, true)
        XCTAssertTrue(host.contains("Qalqalah"))
        XCTAssertTrue(host.contains("Not pronounced"))
    }

    func test_quranReadingSettingsView_should_offerTajweed_inMushafMode() {
        // Arrange
        Storage.save(.quranReadingMode, "mushaf")
        Storage.save(.quranShowTajweed, false)
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }
        let showedOption = host.contains("Tajweed Colors")

        // Act
        host.toggleSwitch(at: 0)
        host.pump(0.3)

        // Assert
        XCTAssertTrue(showedOption)
        XCTAssertEqual(Storage.load(key: .quranShowTajweed) as? Bool, true)
        XCTAssertTrue(host.contains("Qalqalah"), "the colour key shows with the toggle")
    }

    func test_quranReadingSettingsView_should_turnTajweedBackOn_when_reset() {
        // Arrange
        Storage.save(.quranShowTajweed, false)
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }

        // Act
        host.tap("Reset")
        host.pump(0.3)

        // Assert
        XCTAssertEqual(Storage.load(key: .quranShowTajweed) as? Bool, true)
        XCTAssertTrue(host.contains("Qalqalah"))
    }

    func test_quranReadingSettingsView_should_dismissWhenDoneTapped() {
        // Arrange
        let state = SheetState()
        let host = present(state) { ReadingSettingsView(book: .quran) }

        // Act
        host.tap("Done")
        host.pump(0.8)

        // Assert
        XCTAssertFalse(state.isPresented)
    }
}
