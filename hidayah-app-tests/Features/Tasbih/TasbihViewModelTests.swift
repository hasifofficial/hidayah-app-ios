//
//  TasbihViewModelTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class TasbihViewModelTests: XCTestCase {
    override func setUp() {
        super.setUp()
        resetStorage()
        StubURLProtocol.reset()
    }

    private func increment(_ vm: TasbihViewModel, times: Int) {
        for _ in 0..<times {
            vm.increment()
        }
    }

    func test_init_should_startAtFirstPhraseWithZeroCount() {
        // Arrange
        // Nothing to arrange beyond the clean state from setUp.

        // Act
        let vm = TasbihViewModel()

        // Assert
        XCTAssertEqual(vm.target, 33)
        XCTAssertEqual(vm.phrases.count, 3)
        XCTAssertEqual(vm.currentPhrase.nameKey, "tasbih_phrase_1_title")
        XCTAssertEqual(vm.displayedCount, 0)
        XCTAssertEqual(vm.progress, 0)
        XCTAssertFalse(vm.canDecrement)
    }

    func test_increment_should_advanceCountAndProgress() {
        // Arrange
        let vm = TasbihViewModel()

        // Act
        increment(vm, times: 11)

        // Assert
        XCTAssertEqual(vm.count, 11)
        XCTAssertEqual(vm.displayedCount, 11)
        XCTAssertEqual(vm.progress, 11.0 / 33.0, accuracy: 0.0001)
        XCTAssertTrue(vm.canDecrement)
    }

    func test_increment_should_countFreelyWithoutTargetInFreeMode() {
        // Arrange
        let vm = TasbihViewModel()
        vm.toggleFreeCount()

        // Act
        increment(vm, times: 40)

        // Assert
        XCTAssertTrue(vm.isFreeCount)
        XCTAssertEqual(vm.freeCount, 40)
        XCTAssertEqual(vm.displayedCount, 40)
        XCTAssertEqual(vm.count, 0)
        XCTAssertFalse(vm.isCompleting)
    }

    func test_toggleFreeCount_should_switchDisplayedCounter() {
        // Arrange
        let vm = TasbihViewModel()
        increment(vm, times: 3)
        vm.toggleFreeCount()
        increment(vm, times: 5)

        // Act
        vm.toggleFreeCount()

        // Assert
        XCTAssertFalse(vm.isFreeCount)
        XCTAssertEqual(vm.displayedCount, 3)
        XCTAssertEqual(vm.freeCount, 5)
    }

    func test_increment_should_moveToNextPhraseAfterReachingTarget() async {
        // Arrange
        let vm = TasbihViewModel()

        // Act
        increment(vm, times: 33)
        let completingAtTarget = vm.isCompleting
        let progressAtTarget = vm.progress
        await waitUntil(timeout: 3) { !vm.isCompleting }

        // Assert
        XCTAssertTrue(completingAtTarget)
        XCTAssertEqual(progressAtTarget, 1)
        XCTAssertEqual(vm.phraseIndex, 1)
        XCTAssertEqual(vm.count, 0)
        XCTAssertEqual(vm.currentPhrase.nameKey, "tasbih_phrase_2_title")
        XCTAssertFalse(vm.showCompletion)
    }

    func test_increment_should_beIgnoredWhileCompletingRound() {
        // Arrange
        let vm = TasbihViewModel()
        increment(vm, times: 33)

        // Act
        vm.increment()

        // Assert
        XCTAssertEqual(vm.count, 33)
        XCTAssertFalse(vm.canDecrement)
    }

    func test_increment_should_showCompletionAfterLastPhrase() async {
        // Arrange
        let vm = TasbihViewModel()
        vm.phraseIndex = 2

        // Act
        increment(vm, times: 33)
        await waitUntil(timeout: 3) { vm.showCompletion }

        // Assert
        XCTAssertTrue(vm.showCompletion)
        XCTAssertTrue(vm.isCompleting)
        XCTAssertEqual(vm.phraseIndex, 2)
    }

    func test_decrement_should_lowerTargetCount() {
        // Arrange
        let vm = TasbihViewModel()
        increment(vm, times: 2)

        // Act
        vm.decrement()

        // Assert
        XCTAssertEqual(vm.count, 1)
    }

    func test_decrement_should_lowerFreeCountInFreeMode() {
        // Arrange
        let vm = TasbihViewModel()
        vm.toggleFreeCount()
        increment(vm, times: 2)

        // Act
        vm.decrement()

        // Assert
        XCTAssertEqual(vm.freeCount, 1)
        XCTAssertEqual(vm.count, 0)
    }

    func test_decrement_should_notGoBelowZero() {
        // Arrange
        let vm = TasbihViewModel()

        // Act
        vm.decrement()

        // Assert
        XCTAssertEqual(vm.count, 0)
    }

    func test_selectPhrase_should_switchPhraseAndResetCount() {
        // Arrange
        let vm = TasbihViewModel()
        increment(vm, times: 5)

        // Act
        vm.selectPhrase(2)

        // Assert
        XCTAssertEqual(vm.phraseIndex, 2)
        XCTAssertEqual(vm.count, 0)
        XCTAssertEqual(vm.currentPhrase.nameKey, "tasbih_phrase_3_title")
    }

    func test_selectPhrase_should_keepCountWhenSelectingCurrentPhrase() {
        // Arrange
        let vm = TasbihViewModel()
        increment(vm, times: 5)

        // Act
        vm.selectPhrase(0)

        // Assert
        XCTAssertEqual(vm.count, 5)
    }

    func test_selectPhrase_should_beIgnoredWhileCompleting() {
        // Arrange
        let vm = TasbihViewModel()
        increment(vm, times: 33)

        // Act
        vm.selectPhrase(2)

        // Assert
        XCTAssertEqual(vm.phraseIndex, 0)
    }

    func test_resetCurrent_should_resetOnlyTargetCount() {
        // Arrange
        let vm = TasbihViewModel()
        vm.freeCount = 7
        increment(vm, times: 4)

        // Act
        vm.resetCurrent()

        // Assert
        XCTAssertEqual(vm.count, 0)
        XCTAssertEqual(vm.freeCount, 7)
    }

    func test_resetCurrent_should_resetOnlyFreeCountInFreeMode() {
        // Arrange
        let vm = TasbihViewModel()
        increment(vm, times: 4)
        vm.toggleFreeCount()
        increment(vm, times: 6)

        // Act
        vm.resetCurrent()

        // Assert
        XCTAssertEqual(vm.freeCount, 0)
        XCTAssertEqual(vm.count, 4)
    }

    func test_resetCurrent_should_beIgnoredWhileCompleting() {
        // Arrange
        let vm = TasbihViewModel()
        increment(vm, times: 33)

        // Act
        vm.resetCurrent()

        // Assert
        XCTAssertEqual(vm.count, 33)
    }

    func test_startAgain_should_resetEverything() async {
        // Arrange
        let vm = TasbihViewModel()
        vm.phraseIndex = 2
        vm.freeCount = 9
        increment(vm, times: 33)
        await waitUntil(timeout: 3) { vm.showCompletion }
        vm.isFreeCount = true

        // Act
        vm.startAgain()

        // Assert
        XCTAssertEqual(vm.count, 0)
        XCTAssertEqual(vm.freeCount, 0)
        XCTAssertEqual(vm.phraseIndex, 0)
        XCTAssertFalse(vm.isFreeCount)
        XCTAssertFalse(vm.showCompletion)
        XCTAssertFalse(vm.isCompleting)
    }

    func test_progress_should_capAtOne() {
        // Arrange
        let vm = TasbihViewModel()

        // Act
        vm.count = 50

        // Assert
        XCTAssertEqual(vm.progress, 1)
    }
    // MARK: - Free count vibration

    func test_init_should_haveVibrationOffByDefault() {
        // Arrange
        // Nothing to arrange beyond the clean state from setUp.

        // Act
        let vm = TasbihViewModel()

        // Assert
        XCTAssertNil(vm.vibrateInterval)
    }

    func test_increment_should_vibrateEachTimeFreeCountReachesInterval() {
        // Arrange
        var vibrations: [Int] = []
        var vm: TasbihViewModel!
        vm = TasbihViewModel(onReachTarget: { vibrations.append(vm.freeCount) })
        vm.setVibrateInterval(10)
        vm.toggleFreeCount()

        // Act
        increment(vm, times: 35)

        // Assert
        XCTAssertEqual(vibrations, [10, 20, 30])
    }

    func test_increment_should_notVibrateWhenIntervalIsOff() {
        // Arrange
        var vibrations = 0
        let vm = TasbihViewModel(onReachTarget: { vibrations += 1 })
        vm.toggleFreeCount()

        // Act
        increment(vm, times: 100)

        // Assert
        XCTAssertEqual(vibrations, 0)
    }

    func test_increment_should_notVibrateOnIntervalInTargetMode() {
        // Arrange
        var vibrations = 0
        let vm = TasbihViewModel(onReachTarget: { vibrations += 1 })
        vm.setVibrateInterval(5)

        // Act
        increment(vm, times: 10)

        // Assert
        XCTAssertEqual(vibrations, 0)
    }

    func test_increment_should_vibrateWhenRoundReachesTarget() {
        // Arrange
        var vibrations: [Int] = []
        var vm: TasbihViewModel!
        vm = TasbihViewModel(onReachTarget: { vibrations.append(vm.count) })

        // Act
        increment(vm, times: vm.target)

        // Assert
        XCTAssertEqual(vibrations, [vm.target])
    }

    func test_increment_should_vibrateAgainAfterDecrementAndRecount() {
        // Arrange
        var vibrations = 0
        let vm = TasbihViewModel(onReachTarget: { vibrations += 1 })
        vm.setVibrateInterval(3)
        vm.toggleFreeCount()
        increment(vm, times: 3)
        vm.decrement()

        // Act
        vm.increment()

        // Assert
        XCTAssertEqual(vibrations, 2)
    }

    func test_setVibrateInterval_should_turnOffForZeroNegativeOrNil() {
        // Arrange
        let vm = TasbihViewModel()

        // Act & Assert
        vm.setVibrateInterval(33)
        vm.setVibrateInterval(0)
        XCTAssertNil(vm.vibrateInterval)

        vm.setVibrateInterval(33)
        vm.setVibrateInterval(-4)
        XCTAssertNil(vm.vibrateInterval)

        vm.setVibrateInterval(33)
        vm.setVibrateInterval(nil)
        XCTAssertNil(vm.vibrateInterval)
    }

    func test_setVibrateInterval_should_capAtMaximum() {
        // Arrange
        let vm = TasbihViewModel()

        // Act
        vm.setVibrateInterval(9_999_999)

        // Assert
        XCTAssertEqual(vm.vibrateInterval, TasbihViewModel.maxVibrateInterval)
    }

    func test_setVibrateInterval_should_persistAcrossInstances() {
        // Arrange
        let vm = TasbihViewModel()

        // Act
        vm.setVibrateInterval(250)
        let reloaded = TasbihViewModel()

        // Assert
        XCTAssertEqual(reloaded.vibrateInterval, 250)
    }

    func test_setVibrateInterval_should_persistTurningOff() {
        // Arrange
        TasbihViewModel().setVibrateInterval(99)

        // Act
        TasbihViewModel().setVibrateInterval(nil)
        let reloaded = TasbihViewModel()

        // Assert
        XCTAssertNil(reloaded.vibrateInterval)
    }

    func test_vibrateIntervalKey_should_matchStorageKey() {
        // Arrange
        let storageKey = Storage.StorageKey.tasbihFreeCountVibrateInterval.rawValue

        // Act
        let key = TasbihViewModel.vibrateIntervalKey

        // Assert
        XCTAssertEqual(key, storageKey)
    }

    func test_startAgain_should_keepVibrateInterval() {
        // Arrange
        let vm = TasbihViewModel()
        vm.setVibrateInterval(33)

        // Act
        vm.startAgain()

        // Assert
        XCTAssertEqual(vm.vibrateInterval, 33)
    }

    func test_vibrateIntervalOptions_should_listPresetsSmallestFirst() {
        // Arrange
        let vm = TasbihViewModel()

        // Act
        let options = vm.vibrateIntervalOptions

        // Assert
        XCTAssertEqual(options, [33, 99, 100, 1000])
    }

    func test_vibrateIntervalOptions_should_sortCustomNumberIntoList() {
        // Arrange
        let vm = TasbihViewModel()

        // Act
        vm.setVibrateInterval(50)

        // Assert
        XCTAssertEqual(vm.vibrateIntervalOptions, [33, 50, 99, 100, 1000])
    }

    func test_vibrateIntervalOptions_should_notDuplicatePresetWhenSelected() {
        // Arrange
        let vm = TasbihViewModel()

        // Act
        vm.setVibrateInterval(99)

        // Assert
        XCTAssertEqual(vm.vibrateIntervalOptions, [33, 99, 100, 1000])
    }
}
