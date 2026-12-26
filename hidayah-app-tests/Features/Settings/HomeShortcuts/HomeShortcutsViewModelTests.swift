//
//  HomeShortcutsViewModelTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

@MainActor
final class HomeShortcutsViewModelTests: XCTestCase {
    private var store: UserDefaults!

    override func setUp() {
        super.setUp()
        store = UserDefaults(suiteName: "HomeShortcutsViewModelTests.\(UUID())")
    }

    override func tearDown() {
        store = nil
        super.tearDown()
    }

    func test_init_should_startWithDefaults() {
        // Arrange
        // A fresh store with nothing saved.

        // Act
        let vm = HomeShortcutsViewModel(store: store)

        // Assert
        XCTAssertEqual(vm.selected, [.quran, .mathurat, .tasbih])
        XCTAssertEqual(vm.available, [.hisn, .prayer, .qibla, .rakaat, .qada, .haid, .tracker])
        XCTAssertFalse(vm.canAdd)
        XCTAssertTrue(vm.isDefault)
    }

    func test_removeAndAdd_should_saveEachChange() {
        // Arrange
        let vm = HomeShortcutsViewModel(store: store)

        // Act
        vm.remove(.mathurat)
        vm.add(.tracker)

        // Assert
        XCTAssertEqual(vm.selected, [.quran, .tasbih, .tracker])
        XCTAssertEqual(HomeShortcuts.load(from: store), [.quran, .tasbih, .tracker])
        XCTAssertFalse(vm.isDefault)
    }

    func test_add_should_doNothing_when_full() {
        // Arrange
        let vm = HomeShortcutsViewModel(store: store)

        // Act
        vm.add(.tracker)

        // Assert
        XCTAssertEqual(vm.selected, [.quran, .mathurat, .tasbih])
    }

    func test_remove_should_keepLastShortcut() {
        // Arrange
        HomeShortcuts.save([.tasbih], to: store)
        let vm = HomeShortcutsViewModel(store: store)

        // Act
        vm.remove(.tasbih)
        vm.remove(atOffsets: IndexSet(integer: 0))

        // Assert
        XCTAssertEqual(vm.selected, [.tasbih])
        XCTAssertFalse(vm.canRemove)
    }

    func test_move_should_reorderAndSave() {
        // Arrange
        let vm = HomeShortcutsViewModel(store: store)

        // Act
        vm.move(fromOffsets: IndexSet(integer: 2), toOffset: 0)

        // Assert
        XCTAssertEqual(vm.selected, [.tasbih, .quran, .mathurat])
        XCTAssertEqual(HomeShortcuts.load(from: store), [.tasbih, .quran, .mathurat])
    }

    func test_resetToDefault_should_restoreDefaults() {
        // Arrange
        HomeShortcuts.save([.tracker], to: store)
        let vm = HomeShortcutsViewModel(store: store)

        // Act
        vm.resetToDefault()

        // Assert
        XCTAssertEqual(vm.selected, [.quran, .mathurat, .tasbih])
        XCTAssertEqual(HomeShortcuts.load(from: store), [.quran, .mathurat, .tasbih])
    }

    // MARK: Wide screens

    func test_init_should_listWhatHomeShows_when_wide() {
        // Arrange
        // A fresh store with nothing saved.

        // Act
        let vm = HomeShortcutsViewModel(store: store, isWide: true)

        // Assert
        XCTAssertEqual(vm.selected, [.quran, .mathurat, .tasbih, .hisn, .qibla, .rakaat])
        XCTAssertFalse(vm.canAdd)
        XCTAssertTrue(vm.isDefault)
    }

    func test_remove_should_keepEnoughForRow_when_wide() {
        // Arrange
        let vm = HomeShortcutsViewModel(store: store, isWide: true)

        // Act
        vm.remove(.quran)
        vm.remove(.tasbih)
        vm.remove(.hisn)

        // Assert
        let kept: [AppFeature] = [.mathurat, .hisn, .qibla, .rakaat]
        XCTAssertEqual(vm.selected, kept)
        XCTAssertEqual(
            HomeShortcuts.features(picked: HomeShortcuts.load(from: store), fitting: 1000),
            kept
        )
    }

    func test_init_should_keepWidePicks_when_folded() {
        // Arrange
        let picked: [AppFeature] = [.tracker, .qada, .quran, .hisn, .tasbih]
        HomeShortcuts.save(picked, to: store)

        // Act
        let vm = HomeShortcutsViewModel(store: store, isWide: false)

        // Assert
        XCTAssertEqual(vm.selected, picked)
        XCTAssertTrue(vm.isWide)
    }

    // MARK: Feature flags

    func test_init_should_hideDisabledFeatures() {
        // Arrange
        let availability = FeatureAvailability(disabled: [.mathurat, .qada])

        // Act
        let vm = HomeShortcutsViewModel(store: store, availability: availability)

        // Assert
        XCTAssertEqual(vm.selected, [.quran, .tasbih])
        XCTAssertEqual(vm.available, [.hisn, .prayer, .qibla, .rakaat, .haid, .tracker])
        XCTAssertTrue(vm.isDefault)
    }

    func test_save_should_keepDisabledShortcut_forWhenItReturns() {
        // Arrange
        let vm = HomeShortcutsViewModel(store: store, availability: FeatureAvailability(disabled: [.mathurat]))

        // Act
        vm.add(.qibla)

        // Assert
        XCTAssertEqual(HomeShortcuts.load(from: store), [.quran, .tasbih, .qibla, .mathurat])
        XCTAssertEqual(
            store.string(forKey: Storage.StorageKey.homeShortcuts.rawValue),
            "quran,tasbih,qibla,mathurat"
        )
    }

}
