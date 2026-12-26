//
//  HomeView.swift
//  hidayah-app
//

import SwiftUI

/// The first tab: today's date, the Today section with tracker progress,
/// bookmarks and the quick access surahs at a glance.
struct HomeView: View {
    let quranViewModel: SurahListViewModel
    let bookmarkViewModel: BookmarkListViewModel
    let taskManager: TaskManager
    let reflectionModel: HomeReflectionModel
    var now: () -> Date = Date.init
    /// False in split view, where the sidebar already shows the logo.
    var showsLogo = true

    let onOpenFeature: (AppFeature) -> Void
    let onOpenExplore: () -> Void
    let onOpenTracker: () -> Void
    let onOpenBookmarks: () -> Void
    let onSelectBookmark: (BookmarkedSurah) -> Void
    let onSelectSurah: (SurahListResponse) -> Void
    let onOpenSettings: () -> Void
    /// Shows a Qada card under the tracker while fasts are still owed.
    var qadaManager: QadaFastingManager? = nil
    var onOpenQada: () -> Void = {}
    /// Shows the prayer times card above the tracker.
    var prayerManager: PrayerTimesManager? = nil
    var onOpenPrayerTimes: () -> Void = {}
    /// Adds a Hisnul Muslim tab to the bookmarks section.
    var hisnViewModel: HisnulMuslimViewModel? = nil
    var onOpenHisnBookmarks: () -> Void = {}
    var onSelectHisnBookmark: (HisnBookmarkedDua) -> Void = { _ in }

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.featureAvailability) private var availability
    @Environment(\.quickAccessSurahNumbers) private var quickAccessSurahNumbers
    @State private var today = Date()
    @State private var contentWidth: CGFloat = 0
    /// The user's chosen shortcuts, watched so Home updates as soon as
    /// they change in Settings.
    @AppStorage(
        Storage.StorageKey.homeShortcuts.rawValue,
        store: Storage.userDefaults
    ) private var shortcutsSetting = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                dateHeader
                    .readableColumn()
                    .padding(.bottom, 10)
                    .loadAnimation(offset: 12)

                exploreShortcuts
                    .readableColumn()
                    .padding(.bottom, 10)
                    .loadAnimation(delay: 0.04, offset: 12)

                if showsTwoColumns {
                    HStack(alignment: .top, spacing: 0) {
                        todaySection
                            .loadAnimation(delay: 0.08, offset: 12)

                        VStack(alignment: .leading, spacing: 12) {
                            savedSections(asRows: true)
                        }
                        .readableColumn()
                    }
                } else {
                    if showsToday {
                        todaySection
                            .loadAnimation(delay: 0.08, offset: 12)
                    }

                    savedSections(asRows: false)
                }
            }
            .padding(.top, 4)
            .padding(.bottom, 100)
            .exactContentWidth { contentWidth = $0 }
        }
        .background {
            AppGradientBackground()
        }
        // With the sidebar there's no logo, so the greeting becomes a large
        // title beside the sidebar button, as on Explore, instead of sitting
        // under an empty bar.
        .navigationTitle(showsLogo ? "" : NSLocalizedString("home_greeting", comment: ""))
        .navigationBarTitleDisplayMode(showsLogo ? .inline : .large)
        .toolbar {
            if showsLogo {
                logo
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onOpenSettings) {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.primary)
                }
            }
        }
        .onAppear {
            today = now()
            quranViewModel.loadIfNeeded()
            bookmarkViewModel.loadIfNeeded()
            if bookmarkKinds.contains(.hisn) {
                hisnViewModel?.loadIfNeeded()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                today = now()
            }
        }
    }

    // MARK: Columns

    /// Today beside quick access and bookmarks, once there is room for both
    /// and something to show in each.
    private var showsTwoColumns: Bool {
        contentWidth >= ContentWidth.minForTwoColumns
            && showsToday
            && (!quickAccessSurahs.isEmpty || !shownBookmarkKinds.isEmpty)
    }

    private var showsToday: Bool {
        showsPrayer || showsTracker || showsQada
    }

    private var quickAccessSurahs: [SurahListResponse] {
        guard availability.isEnabled(.quran) else { return [] }
        return quranViewModel.surahs.quickAccessSurahs(quickAccessSurahNumbers)
    }

    /// A section shows only once it has bookmarks.
    private var shownBookmarkKinds: [HomeBookmarkKind] {
        bookmarkKinds.filter { bookmarkCount($0) > 0 }
    }

    /// Quick access and bookmarks: sideways rows of cards across the
    /// screen, or lists going down in a column of their own.
    @ViewBuilder
    private func savedSections(asRows: Bool) -> some View {
        quickAccess(asRows: asRows)
            .loadAnimation(delay: 0.12, offset: 12)

        ForEach(shownBookmarkKinds, id: \.self) { kind in
            bookmarksSection(kind, asRows: asRows)
                .loadAnimation(delay: 0.16, offset: 12)
        }
    }

    // MARK: Header

    @ToolbarContentBuilder
    private var logo: some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .topBarLeading) {
                logoImage
            }
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarLeading) {
                logoImage
            }
        }
    }

    private var logoImage: some View {
        Image("hidayah_logo")
            .resizable()
            .scaledToFit()
            .frame(width: 96, height: 44)
            .accessibilityLabel("Hidayah")
    }

    private var dateHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showsLogo {
                Text(NSLocalizedString("home_greeting", comment: ""))
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.title)
                    .accessibilityAddTraits(.isHeader)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(HomeDateFormatter.gregorian(today))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.title)

                Text(HomeDateFormatter.hijri(today))
                    .font(.system(size: 13))
                    .foregroundColor(.textGray)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 4)
    }

    // MARK: Explore

    private var exploreShortcuts: some View {
        HomeShortcutRow(
            features: HomeShortcuts.features(
                picked: HomeShortcuts.decode(shortcutsSetting),
                fitting: contentWidth - 32,
                isEnabled: availability.isEnabled
            ),
            onOpen: onOpenFeature,
            onOpenAll: onOpenExplore
        )
        .padding(.horizontal, 16)
    }

    // MARK: Today

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(NSLocalizedString("home_today_title", comment: ""))

            if showsPrayer, let prayerManager {
                HomePrayerCard(
                    schedule: prayerManager.schedule,
                    hasPlace: prayerManager.hasPlace,
                    isRefreshing: prayerManager.isRefreshing,
                    onOpen: onOpenPrayerTimes
                )
            }

            if showsTracker {
                trackerCard
            }

            if showsQada, let qadaManager {
                HomeQadaCard(
                    ledger: qadaManager.ledger,
                    daysUntilRamadan: qadaManager.daysUntilNextRamadan,
                    onOpen: onOpenQada
                )
                .transition(.opacity)
            }
        }
        .readableColumn()
    }

    private var showsPrayer: Bool {
        availability.isEnabled(.prayer) && prayerManager != nil
    }

    private var showsTracker: Bool {
        availability.isEnabled(.tracker)
    }

    /// The Qada card shows while fasts are still owed.
    private var showsQada: Bool {
        guard availability.isEnabled(.qada), let qadaManager else { return false }
        return qadaManager.ledger.totalRemaining > 0
    }

    private var trackerCard: some View {
        let total = taskManager.tasks.count
        let completed = taskManager.tasks.filter(\.isCompleted).count
        let stats = taskManager.stats

        return Button(action: onOpenTracker) {
            HStack(spacing: 14) {
                TrackerProgressRing(completed: completed, total: total)

                VStack(alignment: .leading, spacing: 4) {
                    Text(NSLocalizedString("tracker_list_header_title", comment: ""))
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.title)

                    summaryText(
                        fallback: HomeTrackerSummary.message(completed: completed, total: total)
                    )

                    HStack(spacing: 8) {
                        (
                            Text(Image(systemName: "flame.fill"))
                                .foregroundColor(.orange)
                            + Text(" ")
                            + Text(
                                String(
                                    format: NSLocalizedString("home_tracker_streak_format", comment: ""),
                                    stats.currentStreak
                                )
                            )
                        )
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.textGray)
                        .lineLimit(1)

                        levelPill(stats.level)
                    }
                }
                // Takes exactly the room between the ring and the arrow, so
                // wrapped text can't push the card wider than the screen.
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.textGray)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.backgroundGray)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.lightGreen.opacity(0.08), lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    /// The level in a pill, in that level's colour from the Levels screen.
    private func levelPill(_ level: Int) -> some View {
        let color = TrackerLevel.color(forLevel: level)

        return HStack(spacing: 3) {
            Image(systemName: "star.circle.fill")
                .font(.system(size: 10, weight: .semibold))

            Text(
                String(
                    format: NSLocalizedString("home_tracker_level_format", comment: ""),
                    level
                )
            )
            .font(.system(size: 11, weight: .bold))
            .lineLimit(1)
        }
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(color.opacity(0.14), in: Capsule())
    }

    private var trackerSnapshot: TrackerSnapshot {
        let tasks = taskManager.orderedTasks

        return TrackerSnapshot(
            completed: tasks.filter(\.isCompleted).count,
            total: tasks.count,
            remainingTasks: tasks.filter { !$0.isCompleted }.map(\.name),
            currentStreak: taskManager.stats.currentStreak,
            level: taskManager.stats.level,
            partOfDay: PartOfDay.current(at: today)
        )
    }

    /// The on-device reflection when one is ready, otherwise the built-in
    /// sentence. Generated text gets a sparkle so it reads as AI-written.
    @ViewBuilder
    private func summaryText(fallback: String) -> some View {
        Group {
            if let message = reflectionModel.message {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.lightGreen)
                        .accessibilityHidden(true)

                    Text(message)
                }
                .transition(.opacity)
            } else {
                Text(fallback)
                    .transition(.opacity)
            }
        }
        .font(.system(size: 13))
        .foregroundColor(.title)
        .fixedSize(horizontal: false, vertical: true)
        .animation(.easeInOut(duration: 0.25), value: reflectionModel.message)
        .task(id: trackerSnapshot) {
            await reflectionModel.generate(for: trackerSnapshot)
        }
    }

    // MARK: Quick access

    @ViewBuilder
    private func quickAccess(asRows: Bool) -> some View {
        let surahs = quickAccessSurahs

        if !surahs.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                sectionHeader(NSLocalizedString("surah_list_quick_access_title", comment: ""))
                    .readableColumn()

                if asRows {
                    VStack(spacing: 0) {
                        ForEach(surahs, id: \.number) { surah in
                            Button {
                                onSelectSurah(surah)
                            } label: {
                                SurahListRowView(
                                    title: surah.englishName ?? "",
                                    subtitle: surah.originAndVerses,
                                    arabicTitle: surah.name ?? "",
                                    surahNumber: surah.number,
                                    badgeText: surah.number.map(String.init)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, -Self.rowGap)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(surahs, id: \.number) { surah in
                                Button {
                                    onSelectSurah(surah)
                                } label: {
                                    QuickAccessSurahCard(surah: surah)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .contentMargins(.horizontal, rowInset, for: .scrollContent)
                    .defaultScrollAnchor(.leading)
                }
            }
        }
    }

    // MARK: Bookmarks

    /// How many bookmarks Home shows; a "See more" card follows when there
    /// are more.
    static let maxBookmarks = 5

    /// Home's bookmark sections: one for each feature that's on.
    private var bookmarkKinds: [HomeBookmarkKind] {
        var kinds: [HomeBookmarkKind] = []
        if availability.isEnabled(.quran) { kinds.append(.quran) }
        if hisnViewModel != nil, availability.isEnabled(.hisn) { kinds.append(.hisn) }
        return kinds
    }

    private func bookmarkCount(_ kind: HomeBookmarkKind) -> Int {
        switch kind {
        case .quran: bookmarkViewModel.bookmarks.count
        case .hisn: hisnViewModel?.bookmarkedDuas.count ?? 0
        }
    }

    /// A bookmark section: a row of up to five cards and a "See more" card
    /// when there are more.
    private func bookmarksSection(_ kind: HomeBookmarkKind, asRows: Bool) -> some View {
        let count = bookmarkCount(kind)
        let openList = kind == .quran ? onOpenBookmarks : onOpenHisnBookmarks
        // With one section it's just "Bookmarks"; with two, each says
        // what it holds.
        let title = bookmarkKinds.count > 1 ? kind.sectionTitleKey : "bookmark_list_header_title"

        return VStack(alignment: .leading, spacing: 10) {
            sectionHeader(
                NSLocalizedString(title, comment: ""),
                seeAllLabel: NSLocalizedString(kind.seeAllLabelKey, comment: ""),
                onSeeAll: openList
            )
            .readableColumn()

            if asRows {
                VStack(spacing: 0) {
                    switch kind {
                    case .quran:
                        quranBookmarkRows
                    case .hisn:
                        hisnBookmarkRows
                    }
                }
                .padding(.vertical, -Self.rowGap)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 10) {
                        switch kind {
                        case .quran:
                            quranBookmarkCards
                        case .hisn:
                            hisnBookmarkCards
                        }

                        if count > Self.maxBookmarks {
                            seeMoreCard(
                                label: NSLocalizedString(kind.seeMoreLabelKey, comment: ""),
                                action: openList
                            )
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .contentMargins(.horizontal, rowInset, for: .scrollContent)
                .defaultScrollAnchor(.leading)
            }
        }
    }

    private var quranBookmarkCards: some View {
        ForEach(bookmarkViewModel.bookmarks.prefix(Self.maxBookmarks)) { item in
            Button {
                onSelectBookmark(item)
            } label: {
                QuickAccessSurahCard(
                    surah: item.surah,
                    detail: String(
                        format: NSLocalizedString("bookmark_list_subtitle", comment: ""),
                        "\(item.bookmark.numberInSurah)"
                    ),
                    illustration: Illustration.bookmark
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var hisnBookmarkCards: some View {
        ForEach((hisnViewModel?.bookmarkedDuas ?? []).prefix(Self.maxBookmarks)) { item in
            Button {
                onSelectHisnBookmark(item)
            } label: {
                HisnBookmarkCard(item: item)
            }
            .buttonStyle(.plain)
        }
    }

    private var quranBookmarkRows: some View {
        ForEach(bookmarkViewModel.bookmarks.prefix(Self.maxBookmarks)) { item in
            Button {
                onSelectBookmark(item)
            } label: {
                SurahListRowView(
                    title: item.surah.englishName ?? "",
                    subtitle: String(
                        format: NSLocalizedString("bookmark_list_subtitle", comment: ""),
                        "\(item.bookmark.numberInSurah)"
                    ),
                    arabicTitle: item.surah.name ?? "",
                    surahNumber: item.surah.number,
                    badgeIllustration: Illustration.bookmark
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var hisnBookmarkRows: some View {
        ForEach((hisnViewModel?.bookmarkedDuas ?? []).prefix(Self.maxBookmarks)) { item in
            Button {
                onSelectHisnBookmark(item)
            } label: {
                HisnBookmarkRow(item: item)
            }
            .buttonStyle(.plain)
        }
    }

    private func seeMoreCard(label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Color.lightGreen.opacity(0.14))

                    Image(systemName: "arrow.right")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.lightGreen)
                }
                .frame(width: 40, height: 40)

                Text(NSLocalizedString("home_see_more", comment: ""))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.title)
            }
            .frame(width: 110)
            .frame(maxHeight: .infinity)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.backgroundGray)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.lightGreen.opacity(0.14), lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    /// Side space for the sideways rows, so they run to the screen edges
    /// while their first card lines up with the other sections.
    private let rowInset: CGFloat = 16

    /// The space list rows keep above and below themselves, taken off the
    /// ends of a list so it lines up with the cards beside it.
    private static let rowGap: CGFloat = 4

    // MARK: Section header

    /// A section title with an optional "See all" button on the right.
    private func sectionHeader(
        _ title: String,
        seeAllLabel: String? = nil,
        onSeeAll: (() -> Void)? = nil
    ) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.title)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            if let onSeeAll {
                Button(action: onSeeAll) {
                    Text(NSLocalizedString("home_see_all", comment: ""))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.lightGreen)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(seeAllLabel ?? NSLocalizedString("home_see_all", comment: ""))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
}

private extension View {
    /// Stretches a Home section across the screen, leading-aligned, so on
    /// wide screens it fills the width like the Surah and Tracker screens
    /// and starts under the large title.
    func readableColumn() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The kinds of bookmark Home shows, each in its own section.
enum HomeBookmarkKind: Hashable {
    case quran
    case hisn

    /// The section title when Home shows both kinds.
    var sectionTitleKey: String {
        switch self {
        case .quran: "bookmark_list_saved_title"
        case .hisn: "hisn_bookmark_list_saved_title"
        }
    }

    var seeAllLabelKey: String {
        switch self {
        case .quran: "home_see_all_bookmarks_accessibility"
        case .hisn: "home_see_all_hisn_bookmarks_accessibility"
        }
    }

    var seeMoreLabelKey: String {
        switch self {
        case .quran: "home_see_more_bookmarks_accessibility"
        case .hisn: "home_see_more_hisn_bookmarks_accessibility"
        }
    }
}

/// The encouraging line under today's tracker count on Home.
enum HomeTrackerSummary {
    static func message(completed: Int, total: Int) -> String {
        let remaining = max(total - completed, 0)

        if total == 0 {
            return NSLocalizedString("home_tracker_summary_empty", comment: "")
        }
        if remaining == 0 {
            return NSLocalizedString("home_tracker_summary_done", comment: "")
        }
        if completed == 0 {
            return String(
                format: NSLocalizedString("home_tracker_summary_start", comment: ""),
                total
            )
        }
        if remaining == 1 {
            return NSLocalizedString("home_tracker_summary_one_left", comment: "")
        }

        let percent = Int((Double(completed) / Double(total) * 100).rounded())
        return String(
            format: NSLocalizedString("home_tracker_summary_progress", comment: ""),
            remaining,
            percent
        )
    }
}

/// Today's date on the Gregorian and Hijri calendars for the Home header.
enum HomeDateFormatter {
    static func gregorian(
        _ date: Date,
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("EEEEdMMMMyyyy")
        return formatter.string(from: date)
    }

    /// Uses the Umm al-Qura calendar, which can differ by a day from local
    /// moon-sighting announcements.
    static func hijri(
        _ date: Date,
        locale: Locale = .appLanguage,
        timeZone: TimeZone = .current
    ) -> String {
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = timeZone

        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateFormat = "d MMMM y"
        return String(
            format: NSLocalizedString("home_hijri_date_format", comment: ""),
            formatter.string(from: date)
        )
    }
}

/// Today's progress as a ring with "done/total" in the middle.
private struct TrackerProgressRing: View {
    let completed: Int
    let total: Int

    private var progress: Double {
        total > 0 ? Double(completed) / Double(total) : 0
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.lightGreen.opacity(0.16), lineWidth: 6)

            Circle()
                .trim(from: 0, to: CGFloat(min(progress, 1)))
                .stroke(
                    Color.lightGreen,
                    style: StrokeStyle(lineWidth: 6, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.4), value: progress)

            Text("\(completed)/\(total)")
                .font(.system(size: 12, weight: .bold))
                .monospacedDigit()
                .foregroundColor(.title)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(9)
        }
        .frame(width: 58, height: 58)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            String(
                format: NSLocalizedString("home_tracker_progress_format", comment: ""),
                completed,
                total
            )
        )
    }
}
