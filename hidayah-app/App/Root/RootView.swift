//
//  RootView.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import SwiftUI
import Observation
import UIKit

enum AppTab: Int, Hashable, Identifiable, CaseIterable {
    case home
    case reading
    case tracker
    case search

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .home:
            return NSLocalizedString(
                "home_tab_title",
                comment: ""
            )
        case .reading:
            return NSLocalizedString(
                "reading_tab_title",
                comment: ""
            )
        case .tracker:
            return NSLocalizedString(
                "tracker_list_tab_bar_title",
                comment: ""
            )
        case .search:
            return NSLocalizedString(
                "search_header_title",
                comment: ""
            )
        }
    }

    var icon: String {
        switch self {
        case .home:
            return "house"
        case .reading:
            return "book"
        case .tracker:
            return "checklist.unchecked"
        case .search:
            return "magnifyingglass"
        }
    }

    var selectedIcon: String {
        switch self {
        case .home:
            return "house.fill"
        case .reading:
            return "book.fill"
        case .tracker:
            return "checklist.checked"
        case .search:
            return "magnifyingglass"
        }
    }
}

struct RootView: View {
    private let surahService: SurahService
    private let taskManager: TaskManager
    private let featureFlags: FeatureFlags
    private let prayerManager: PrayerTimesManager

    @Bindable private var router: AppRouter

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var useSplitView = false
    @State private var isSidebarOpen = false
    /// Whether the window is wide enough for the sidebar to stay open.
    @State private var keepsSidebarOpen = false
    /// Whether the window has room for a list beside what is open from it.
    @State private var fitsListAndDetail = true

    @AppStorage(
        Storage.StorageKey.quranReadingMode.rawValue,
        store: Storage.userDefaults
    ) private var readingMode = QuranReadingMode.list
    @State private var quranViewModel: SurahListViewModel
    @State private var bookmarkViewModel: BookmarkListViewModel
    @State private var noteListViewModel = QuranNoteListViewModel()
    @State private var searchViewModel: SearchViewModel
    @State private var mathuratViewModel: MathuratViewModel
    @State private var hisnViewModel: HisnulMuslimViewModel
    @State private var reflectionModel: HomeReflectionModel
    /// Shared so the count survives leaving and reopening Tasbih.
    @State private var tasbihViewModel = TasbihViewModel()
    /// The phone lies face up on the mat, where vibrations can't be felt,
    /// so it shows the count and cues on screen; the Watch taps instead.
    @State private var rakaatViewModel: RakaatViewModel
    @State private var qiblaViewModel: QiblaViewModel
    @State private var qadaViewModel: QadaFastingViewModel
    @State private var haidViewModel: HaidViewModel
    @State private var prayerViewModel: PrayerTimesViewModel
    @State private var prayerSetupViewModel: PrayerSetupViewModel

    /// The release whose What's New screen shows on launch until seen;
    /// nil never shows it. The feature flags can hide it or some pages.
    private let bundledWhatsNewRelease: WhatsNewRelease?

    init(
        surahService: SurahService,
        taskManager: TaskManager,
        router: AppRouter,
        mathuratLoader: MathuratLoading = BundleMathuratLoader(),
        hisnLoader: HisnLoading = BundleHisnLoader(),
        reflectionGenerator: any TrackerReflectionGenerating = TrackerReflection.makeDefault(),
        whatsNewRelease: WhatsNewRelease? = .current,
        qiblaSensor: QiblaSensing? = nil,
        qadaManager: QadaFastingManager = .shared,
        haidManager: HaidManager = .shared,
        featureFlags: FeatureFlags = .shared,
        prayerManager: PrayerTimesManager = .shared
    ) {
        self.surahService = surahService
        self.featureFlags = featureFlags
        self.prayerManager = prayerManager
        _rakaatViewModel = State(
            initialValue: RakaatViewModel(
                playsHaptics: false,
                latestPrayer: { prayerManager.latestPrayer(at: $0) }
            )
        )
        _prayerViewModel = State(initialValue: PrayerTimesViewModel(manager: prayerManager))
        _prayerSetupViewModel = State(
            initialValue: PrayerSetupViewModel(settings: PrayerSettingsViewModel(manager: prayerManager))
        )
        _qadaViewModel = State(initialValue: QadaFastingViewModel(manager: qadaManager))
        _haidViewModel = State(initialValue: HaidViewModel(manager: haidManager))
        _qiblaViewModel = State(
            initialValue: QiblaViewModel(sensor: qiblaSensor ?? CoreLocationQiblaSensor())
        )
        self.taskManager = taskManager
        self.router = router
        self.bundledWhatsNewRelease = whatsNewRelease

        let quranViewModel = SurahListViewModel(
            surahService: surahService
        )
        let bookmarkViewModel = BookmarkListViewModel(
            surahService: surahService
        )
        let searchViewModel = SearchViewModel(
            surahService: surahService,
            mathuratLoader: mathuratLoader,
            hisnLoader: hisnLoader,
            prayers: { prayerManager.activeSchedule }
        )

        quranViewModel.onError = { [router] message in
            router.errorMessage = message
        }
        bookmarkViewModel.onError = { [router] message in
            router.errorMessage = message
        }
        searchViewModel.onError = { [router] message in
            router.errorMessage = message
        }

        searchViewModel.onSelectSurah = { [router] surah in
            guard let surahNumber = surah.number else { return }

            router.searchPath.append(
                .surahDetail(
                    surahNumber: surahNumber,
                    title: surah.englishName,
                    bookmarkedAyah: nil
                )
            )
        }

        searchViewModel.onSelectBookmark = { [router] item in
            guard let surahNumber = item.surah.number else { return }

            router.searchPath.append(
                .surahDetail(
                    surahNumber: surahNumber,
                    title: item.surah.englishName,
                    bookmarkedAyah: item.bookmark.numberInSurah
                )
            )
        }

        searchViewModel.onSelectNote = { [router] item in
            router.searchPath.append(
                .surahDetail(
                    surahNumber: item.note.surahNumber,
                    title: item.surahName,
                    bookmarkedAyah: item.note.numberInSurah
                )
            )
        }

        searchViewModel.onSelectMathurat = { [router] entry in
            router.openMathurat(edition: MathuratEdition.saved(), focusOrder: entry.order)
        }

        searchViewModel.onSelectHisn = { [router] chapter in
            router.searchPath.append(.hisnChapter(id: chapter.id))
        }

        _quranViewModel = State(initialValue: quranViewModel)
        _bookmarkViewModel = State(initialValue: bookmarkViewModel)
        _searchViewModel = State(initialValue: searchViewModel)
        _mathuratViewModel = State(
            initialValue: MathuratViewModel(
                loader: mathuratLoader,
                prayers: { prayerManager.activeSchedule }
            )
        )
        _hisnViewModel = State(
            initialValue: HisnulMuslimViewModel(loader: hisnLoader)
        )
        _reflectionModel = State(
            initialValue: HomeReflectionModel(generator: reflectionGenerator)
        )
    }

    var body: some View {
        Group {
            if useSplitView {
                splitView
            } else {
                legacyTabView
            }
        }
        .tint(.lightGreen)
        .environment(router)
        .onAppear {
            updateLayoutForCurrentTraits()
        }
        .onChange(of: horizontalSizeClass) { _, _ in
            updateLayoutForCurrentTraits()
        }
        .onChange(of: hasPushedNavigation) { _, _ in
            updateLayoutForCurrentTraits()
        }
        .environment(taskManager)
        .sheet(
            isPresented: $router.settingsPresented,
            onDismiss: { router.settingsPath = [] }
        ) {
            SettingsSheet(
                surahService: surahService,
                taskManager: taskManager,
                rakaatFocusMode: $rakaatViewModel.usesFocusScreen,
                prayerManager: prayerManager,
                mathuratViewModel: mathuratViewModel,
                hisnViewModel: hisnViewModel,
                isWide: useSplitView,
                initialPath: router.settingsPath
            )
            .presentationBackground(.sheetBackground)
            .environment(taskManager)
        }
        .sheet(isPresented: $router.whatsNewPresented) {
            if let whatsNewRelease {
                WhatsNewView(release: whatsNewRelease)
            }
        }
        .task {
            // Waits for the flags download so a release turned off in the
            // config never flashes up; offline it shows after the timeout.
            await featureFlags.refresh()
            if whatsNewRelease?.isUnseen == true {
                router.whatsNewPresented = true
            }
        }
        .alert(
            router.errorMessage ?? "",
            isPresented: Binding(
                get: { router.errorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        router.errorMessage = nil
                    }
                }
            )
        ) {
            Button(NSLocalizedString("common_ok", comment: "")) {
                router.errorMessage = nil
            }
        }
        .onChange(of: availability, initial: true) { _, availability in
            router.apply(availability)
            prayerManager.setEnabled(availability.isEnabled(.prayer))
        }
        // Last, so every screen and sheet above can hide features that are
        // turned off.
        .environment(\.featureAvailability, availability)
        .environment(\.quickAccessSurahNumbers, featureFlags.quickAccessSurahNumbers)
        .environment(\.isQiblaAREnabled, featureFlags.isQiblaAREnabled)
        .environment(\.whatsNewRelease, featureFlags.whatsNew(.current))
    }

    /// What's New as the feature flags allow it.
    private var whatsNewRelease: WhatsNewRelease? {
        featureFlags.whatsNew(bundledWhatsNewRelease)
    }

    /// The features the remote feature flags leave on.
    private var availability: FeatureAvailability {
        featureFlags.availability
    }

    private var hasPushedNavigation: Bool {
        !router.homePath.isEmpty
            || !router.readingPath.isEmpty
            || !router.searchPath.isEmpty
            || !router.trackerPath.isEmpty
    }

    private func updateLayoutForCurrentTraits() {
        useSplitView = horizontalSizeClass == .regular
    }

    /// The sidebar beside the open screen, or beside a list and what is
    /// open from it where both fit.
    private var splitView: some View {
        Group {
            if fitsListAndDetail, let split = ListDetailPath(router.currentPath) {
                listDetailSplitView(split)
            } else {
                NavigationSplitView(columnVisibility: sidebarVisibility(hidden: .detailOnly)) {
                    sidebar
                } detail: {
                    selectedTabContent
                }
            }
        }
        .navigationSplitViewStyle(.balanced)
        .onGeometryChange(for: Bool.self) { $0.size.width >= Self.minWidthForOpenSidebar } action: {
            keepsSidebarOpen = $0
        }
        .onGeometryChange(for: Bool.self) { $0.size.width >= Self.minWidthForListAndDetail } action: {
            fitsListAndDetail = $0
        }
        .onChange(of: keepsSidebarOpen, initial: true) { _, keepsOpen in
            isSidebarOpen = keepsOpen
        }
    }

    private func listDetailSplitView(_ split: ListDetailPath) -> some View {
        let path = Binding(
            get: { ListDetailPath(router.currentPath) ?? split },
            set: { router.currentPath = $0.path }
        )

        return NavigationSplitView(columnVisibility: sidebarVisibility(hidden: .doubleColumn)) {
            sidebar
        } content: {
            ReadingListColumn(
                path: path,
                // From the sidebar there is nowhere to go back to.
                onLeave: router.selectedTab == .reading
                    ? nil
                    : { router.currentPath = split.before },
                destination: { route in destination(for: route) }
            )
            .id([split.root] + split.before)
            .navigationSplitViewColumnWidth(min: 300, ideal: 340, max: 400)
        } detail: {
            ReadingDetailColumn(
                path: path,
                destination: { route in destination(for: route) }
            )
        }
    }

    private var sidebar: some View {
        SidebarView(
            selection: router.sidebarItem,
            onSelect: { item in
                router.open(item)
                // Where the sidebar would squeeze the screen, it only stays
                // open to choose from.
                if !keepsSidebarOpen {
                    withAnimation { isSidebarOpen = false }
                }
            },
            onOpenSettings: { router.settingsPresented = true }
        )
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
        .toolbar {
            sidebarLogo
        }
    }

    /// The columns to show: all of them with the sidebar open, `hidden`
    /// without it, and only the page while the Mushaf is open.
    private func sidebarVisibility(
        hidden: NavigationSplitViewVisibility
    ) -> Binding<NavigationSplitViewVisibility> {
        Binding(
            get: {
                if isMushafOpen { return .detailOnly }
                return isSidebarOpen ? .all : hidden
            },
            set: { visibility in
                guard !isMushafOpen else { return }
                isSidebarOpen = visibility != hidden && visibility != .detailOnly
            }
        )
    }

    /// The narrowest window that shows the sidebar beside its content from
    /// the start: an iPad in landscape. An unfolded Duo and an iPad held
    /// upright keep it behind its button.
    private nonisolated static let minWidthForOpenSidebar: CGFloat = 1000

    /// The narrowest window that shows a list beside a surah or chapter. In
    /// a smaller iPad window the page opens over the list, as on a phone.
    private nonisolated static let minWidthForListAndDetail: CGFloat = 700

    /// Whether the screen on top is a surah shown as Mushaf pages, which
    /// take the whole screen.
    private var isMushafOpen: Bool {
        guard case .surahDetail = router.currentPath.last else { return false }
        return readingMode == .mushaf
    }

    @ToolbarContentBuilder
    private var sidebarLogo: some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .topBarLeading) {
                sidebarLogoImage
            }
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarLeading) {
                sidebarLogoImage
            }
        }
    }

    private var sidebarLogoImage: some View {
        Image("hidayah_logo")
            .resizable()
            .scaledToFit()
            .frame(width: 96, height: 44)
            .accessibilityLabel("Hidayah")
    }

    private var tabSelectionBinding: Binding<AppTab> {
        Binding(
            get: { router.selectedTab },
            set: { router.selectTab($0, clearingPaths: useSplitView) }
        )
    }

    @ViewBuilder
    private var selectedTabContent: some View {
        switch router.selectedTab {
        case .home:
            homeTab
        case .reading:
            readingTab
        case .tracker:
            trackerTab
        case .search:
            searchTab
        }
    }

    private var legacyTabView: some View {
        TabView(selection: tabSelectionBinding) {
            homeTab
                .tabItem {
                    tabLabel(.home)
                }
                .tag(AppTab.home)

            if availability.isVisible(.reading) {
                readingTab
                    .tabItem {
                        tabLabel(.reading)
                    }
                    .tag(AppTab.reading)
            }

            if availability.isVisible(.tracker) {
                trackerTab
                    .tabItem {
                        tabLabel(.tracker)
                    }
                    .tag(AppTab.tracker)
            }

            if availability.isVisible(.search) {
                searchTab
                    .tabItem {
                        tabLabel(.search)
                    }
                    .tag(AppTab.search)
            }
        }
        .background(TabBarIconConfigurator(tabs: availability.visibleTabs))
    }

    private func tabLabel(_ tab: AppTab) -> some View {
        Label {
            Text(tab.title)
        } icon: {
            tabIcon(tab, selected: false)
        }
    }

    private func tabIcon(
        _ tab: AppTab,
        selected: Bool
    ) -> some View {
        tabImage(selected ? tab.selectedIcon : tab.icon)
    }

    private func tabImage(_ systemName: String) -> Image {
        let configuration = UIImage.SymbolConfiguration(
            pointSize: 22,
            weight: .regular
        )

        guard let symbol = UIImage(
            systemName: systemName,
            withConfiguration: configuration
        ) else {
            return Image(systemName: systemName)
        }

        let renderer = UIGraphicsImageRenderer(size: symbol.size)
        let image = renderer.image { _ in
            symbol.draw(at: .zero)
        }

        return Image(
            uiImage: image.withRenderingMode(.alwaysTemplate)
        )
    }

    private var homeTab: some View {
        NavigationStack(path: $router.homePath) {
            HomeView(
                quranViewModel: quranViewModel,
                bookmarkViewModel: bookmarkViewModel,
                taskManager: taskManager,
                reflectionModel: reflectionModel,
                showsLogo: !useSplitView,
                onOpenFeature: { feature in
                    router.open(feature)
                },
                onOpenExplore: {
                    router.homePath.append(.explore)
                },
                onOpenTracker: {
                    router.selectTab(.tracker)
                },
                onOpenBookmarks: {
                    router.homePath.append(.bookmarkList)
                },
                onSelectBookmark: { item in
                    guard let surahNumber = item.surah.number else { return }

                    router.homePath.append(
                        .surahDetail(
                            surahNumber: surahNumber,
                            title: item.surah.englishName,
                            bookmarkedAyah: item.bookmark.numberInSurah
                        )
                    )
                },
                onSelectSurah: { surah in
                    guard let surahNumber = surah.number else { return }

                    router.homePath.append(
                        .surahDetail(
                            surahNumber: surahNumber,
                            title: surah.englishName,
                            bookmarkedAyah: nil
                        )
                    )
                },
                onOpenSettings: {
                    router.settingsPresented = true
                },
                qadaManager: qadaViewModel.manager,
                onOpenQada: {
                    router.homePath.append(.qadaFasting)
                },
                prayerManager: prayerManager,
                onOpenPrayerTimes: {
                    router.homePath.append(.prayerTimes)
                },
                hisnViewModel: hisnViewModel,
                onOpenHisnBookmarks: {
                    router.homePath.append(.hisnBookmarks)
                },
                onSelectHisnBookmark: { item in
                    hisnViewModel.focusedDuaID = item.dua.id
                    router.homePath.append(.hisnChapter(id: item.chapter.id))
                }
            )
            .navigationDestination(for: AppRoute.self) { route in
                destination(for: route)
            }
        }
    }

    private var readingTab: some View {
        NavigationStack(path: $router.readingPath) {
            ReadingView(
                onOpenQuran: {
                    router.readingPath.append(.quranList)
                },
                onOpenMathurat: {
                    router.readingPath.append(.mathurat)
                },
                onOpenHisnulMuslim: {
                    router.readingPath.append(.hisnulMuslim)
                },
                onOpenSettings: {
                    router.settingsPresented = true
                }
            )
            .navigationDestination(for: AppRoute.self) { route in
                destination(for: route)
                    // The sidebar opens a feature directly, so there is no
                    // Reading page to go back to.
                    .navigationBarBackButtonHidden(
                        useSplitView && router.readingPath == [route] && router.sidebarItem != nil
                    )
            }
        }
    }

    private var quranListDestination: some View {
        SurahListView(
            viewModel: quranViewModel,
            onSelect: { surah in
                guard let surahNumber = surah.number else { return }

                router.push(
                    .surahDetail(
                        surahNumber: surahNumber,
                        title: surah.englishName,
                        bookmarkedAyah: nil
                    )
                )
            },
            onOpenBookmarks: {
                router.push(.bookmarkList)
            },
            onOpenNotes: {
                router.push(.noteList)
            },
            onOpenLastRead: { lastRead in
                guard let surahNumber = lastRead.surah.number else { return }

                router.push(
                    .surahDetail(
                        surahNumber: surahNumber,
                        title: lastRead.surah.englishName,
                        bookmarkedAyah: lastRead.position.numberInSurah
                    )
                )
            },
            onOpenSettings: {
                router.settingsPresented = true
            }
        )
    }

    private var mathuratDestination: some View {
        MathuratView(
            viewModel: mathuratViewModel,
            focusOrder: $router.mathuratFocusOrder,
            focusEdition: $router.mathuratFocusEdition,
            onOpenSettings: {
                router.settingsPresented = true
            }
        )
    }

    private var tasbihDestination: some View {
        TasbihView(
            onOpenSettings: {
                router.settingsPresented = true
            },
            viewModel: tasbihViewModel
        )
    }

    private var trackerTab: some View {
        NavigationStack(path: $router.trackerPath) {
            TrackerListView(
                taskManager: taskManager,
                onOpenCalendar: {
                    router.trackerPath.append(.trackerCalendar)
                },
                onOpenAchievements: {
                    router.trackerPath.append(.trackerAchievements)
                },
                onOpenLevels: {
                    router.trackerPath.append(.trackerLevels)
                },
                onOpenSettings: {
                    router.settingsPresented = true
                }
            )
            .navigationDestination(for: AppRoute.self) { route in
                destination(for: route)
            }
        }
    }

    private var searchTab: some View {
        NavigationStack(path: $router.searchPath) {
            SearchView(viewModel: searchViewModel)
                .navigationTitle(AppTab.search.title)
                .navigationBarTitleDisplayMode(.large)
                .searchable(
                    text: Binding(
                        get: { searchViewModel.keyword },
                        set: { searchViewModel.updateKeyword($0) }
                    ),
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text(
                        NSLocalizedString(
                            "search_textfield_placeholder",
                            comment: ""
                        )
                    )
                )
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            router.settingsPresented = true
                        } label: {
                            Image(systemName: "ellipsis")
                                .foregroundColor(.primary)
                        }
                    }
                }
                .onAppear {
                    searchViewModel.loadIfNeeded()
                }
                .onChange(of: router.searchPath) { _, path in
                    if path.isEmpty {
                        searchViewModel.refreshBookmarks()
                    }
                }
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case .explore:
            ExploreView(
                onOpenSettings: { router.settingsPresented = true },
                onOpen: { feature in router.open(feature) }
            )
        case .quranList:
            quranListDestination
        case .mathurat:
            mathuratDestination
        case .hisnulMuslim:
            HisnulMuslimView(
                viewModel: hisnViewModel,
                onSelect: { chapter in router.push(.hisnChapter(id: chapter.id)) },
                onOpenBookmarks: { router.push(.hisnBookmarks) },
                onOpenSettings: { router.settingsPresented = true }
            )
        case .hisnBookmarks:
            HisnBookmarkListView(
                viewModel: hisnViewModel,
                onSelect: { chapter in router.push(.hisnChapter(id: chapter.id)) },
                onOpenSettings: { router.settingsPresented = true }
            )
        case .hisnChapter(let id):
            HisnChapterView(
                viewModel: hisnViewModel,
                chapterID: id,
                onOpenSettings: { router.settingsPresented = true }
            )
            .id(route)
        case .tasbih:
            tasbihDestination
        case .qibla:
            QiblaView(viewModel: qiblaViewModel)
        case .rakaat:
            RakaatView(
                viewModel: rakaatViewModel,
                onOpenTasbih: availability.isEnabled(.tasbih) ? { router.open(.tasbih) } : nil,
                onOpenSettings: { router.settingsPresented = true }
            )
        case .qadaFasting:
            QadaFastingView(
                viewModel: qadaViewModel,
                onOpenSettings: { router.settingsPresented = true }
            )
        case .haid:
            HaidView(
                viewModel: haidViewModel,
                onOpenCalendar: { router.push(.haidCalendar) },
                onOpenSettings: { router.settingsPresented = true }
            )
        case .haidCalendar:
            HaidCalendarView(viewModel: HaidCalendarViewModel(haid: haidViewModel))
        case .prayerTimes:
            PrayerTimesView(
                viewModel: prayerViewModel,
                setupViewModel: prayerSetupViewModel,
                onChoosePlace: { router.openSettings(at: .prayerPlace) },
                onOpenSettings: { router.openSettings(at: .prayerSettings) }
            )
        case .surahDetail(let surahNumber, let title, let bookmarkedAyah):
            SurahDetailScreen(
                surahService: surahService,
                surahNumber: surahNumber,
                title: title,
                bookmarkedAyah: bookmarkedAyah
            )
            // Another surah chosen beside the list is a new screen.
            .id(route)
        case .trackerCalendar:
            TrackerCalendarView(
                taskManager: taskManager,
                onSelectDay: { dayKey in
                    router.trackerPath.append(.trackerDay(dayKey: dayKey))
                }
            )
            .environment(taskManager)
        case .trackerAchievements:
            TrackerAchievementsView(taskManager: taskManager) {
                router.push(.trackerLevels)
            }
        case .trackerLevels:
            TrackerLevelsView(taskManager: taskManager)
        case .trackerDay(let dayKey):
            TrackerDayDetailView(
                taskManager: taskManager,
                dayKey: dayKey,
                record: taskManager.record(for: dayKey)
            )
        case .bookmarkList:
            bookmarkListDestination
        case .noteList:
            noteListDestination
        }
    }

    private var noteListDestination: some View {
        QuranNoteListView(
            viewModel: noteListViewModel,
            onSelect: { item in
                router.push(
                    .surahDetail(
                        surahNumber: item.note.surahNumber,
                        title: item.surahName,
                        bookmarkedAyah: item.note.numberInSurah
                    )
                )
            },
            onOpenSettings: {
                router.settingsPresented = true
            }
        )
    }

    private var bookmarkListDestination: some View {
        BookmarkListView(
            viewModel: bookmarkViewModel,
            onSelect: { bookmark in
                guard let surahNumber = bookmark.surah.number else { return }

                router.push(
                    .surahDetail(
                        surahNumber: surahNumber,
                        title: bookmark.surah.englishName,
                        bookmarkedAyah: bookmark.bookmark.numberInSurah
                    )
                )
            },
            onOpenSettings: {
                router.settingsPresented = true
            }
        )
    }
}

private struct SettingsSheet: View {
    let taskManager: TaskManager
    /// The Rakaat counter's own focus mode setting, so a change here shows
    /// at once on a counter screen open behind the sheet.
    @Binding var rakaatFocusMode: Bool
    let prayerManager: PrayerTimesManager
    let mathuratViewModel: MathuratViewModel
    let hisnViewModel: HisnulMuslimViewModel
    /// Whether the window behind the sheet is wide. The sheet itself isn't.
    let isWide: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.featureAvailability) private var availability
    @State private var path: [SettingsRoute]
    @State private var prayerSettingsViewModel: PrayerSettingsViewModel
    @State private var viewModel: SettingsViewModel
    @State private var errorMessage: String?

    init(
        surahService: SurahService,
        taskManager: TaskManager,
        rakaatFocusMode: Binding<Bool>,
        prayerManager: PrayerTimesManager,
        mathuratViewModel: MathuratViewModel,
        hisnViewModel: HisnulMuslimViewModel,
        isWide: Bool,
        initialPath: [SettingsRoute] = []
    ) {
        self.taskManager = taskManager
        self.mathuratViewModel = mathuratViewModel
        self.hisnViewModel = hisnViewModel
        self.isWide = isWide
        _rakaatFocusMode = rakaatFocusMode
        self.prayerManager = prayerManager
        _path = State(initialValue: initialPath)
        _prayerSettingsViewModel = State(
            initialValue: PrayerSettingsViewModel(manager: prayerManager)
        )
        _viewModel = State(
            initialValue: SettingsViewModel(
                surahService: surahService
            )
        )
    }

    var body: some View {
        NavigationStack(path: $path) {
            SettingsView(
                viewModel: viewModel,
                onOpenTrackerSettings: {
                    path.append(.trackerSettings)
                },
                onOpenWidgetGuide: {
                    path.append(.widgetGuide)
                },
                onOpenHomeShortcuts: {
                    path.append(.homeShortcuts)
                },
                onOpenPrayerSettings: {
                    path.append(.prayerSettings)
                },
                onOpenQuranSettings: {
                    path.append(.quranSettings)
                },
                onOpenMathuratSettings: {
                    path.append(.mathuratSettings)
                },
                onOpenHisnSettings: {
                    path.append(.hisnSettings)
                },
                rakaatFocusMode: $rakaatFocusMode
            )
            .navigationTitle(
                NSLocalizedString(
                    "setting_header_title",
                    comment: ""
                )
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(.gray)
                    }
                }
            }
            .navigationDestination(for: SettingsRoute.self) { route in
                switch route {
                case .homeShortcuts:
                    HomeShortcutsView(
                        viewModel: HomeShortcutsViewModel(availability: availability, isWide: isWide)
                    )
                case .trackerSettings:
                    TrackerSettingsView(
                        onManageCategories: {
                            path.append(.manageCategories)
                        },
                        onResetDailyProgress: {
                            taskManager.resetDailyTasks()
                            popToSettings()
                        },
                        onResetAll: {
                            taskManager.resetAll()
                            popToSettings()
                        },
                        dayStartMinutes: taskManager.dayStartMinutes,
                        onChangeDayStart: { minutes in
                            taskManager.setDayStartMinutes(minutes)
                        }
                    )
                    .navigationTitle(
                        NSLocalizedString(
                            "setting_tracker_header_title",
                            comment: ""
                        )
                    )
                    .navigationBarTitleDisplayMode(.inline)
                case .widgetGuide:
                    WidgetGuideView(
                        taskManager: taskManager,
                        prayerSchedule: availability.isEnabled(.prayer) ? prayerManager.schedule : nil
                    )
                case .prayerSettings:
                    PrayerSettingsView(
                        viewModel: prayerSettingsViewModel,
                        onOpen: { path.append($0) }
                    )
                case .prayerNotifications:
                    PrayerNotificationSettingsView(viewModel: prayerSettingsViewModel)
                case .prayerAdjustments:
                    PrayerAdjustmentsView(viewModel: prayerSettingsViewModel)
                case .prayerPlace:
                    PrayerPlaceView(viewModel: prayerSettingsViewModel)
                case .quranSettings:
                    QuranSettingsView(viewModel: viewModel)
                case .mathuratSettings:
                    MathuratSettingsView(viewModel: mathuratViewModel)
                case .hisnSettings:
                    HisnSettingsView(viewModel: hisnViewModel)
                case .manageCategories:
                    ManageCategoryView(
                        taskManager: taskManager
                    )
                }
            }
        }
        .interactiveDismissDisabled()
        .environment(taskManager)
        .task {
            viewModel.loadEditionsIfNeeded()
        }
        .onAppear {
            viewModel.onError = { message in
                errorMessage = message
            }        }
        .alert(
            errorMessage ?? "",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        errorMessage = nil
                    }
                }
            )
        ) {
            Button(NSLocalizedString("common_ok", comment: "")) {
                errorMessage = nil
            }
        }
    }

    private func popToSettings() {
        if !path.isEmpty {
            path.removeLast()
        }
    }
}

private struct TabBarIconConfigurator: UIViewRepresentable {
    /// The tabs shown, in tab bar order.
    let tabs: [AppTab]

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false

        DispatchQueue.main.async {
            configure()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            configure()
        }

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            configure()
        }
    }

    private func configure() {
        guard let windowScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first,
              let rootViewController = windowScene.windows
            .first(where: \.isKeyWindow)?
            .rootViewController,
              let tabBarController = findTabBarController(
                in: rootViewController
              ),
              let items = tabBarController.tabBar.items,
              items.count == tabs.count else {
            return
        }

        for (tab, item) in zip(tabs, items) {
            let image = UIImage(systemName: tab.icon)
            let selectedImage = UIImage(systemName: tab.selectedIcon)
            item.image = image?.withRenderingMode(.alwaysTemplate)
            item.selectedImage = selectedImage?.withRenderingMode(.alwaysTemplate)
        }
    }

    private func findTabBarController(
        in viewController: UIViewController
    ) -> UITabBarController? {
        if let tabBarController = viewController as? UITabBarController {
            return tabBarController
        }

        for child in viewController.children {
            if let tabBarController = findTabBarController(in: child) {
                return tabBarController
            }
        }

        return nil
    }
}
