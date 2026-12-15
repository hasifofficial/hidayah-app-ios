//
//  MushafViewModel.swift
//  hidayah-app
//

import CoreText
import Foundation
import Observation

@MainActor
@Observable
final class MushafViewModel {
    typealias Ayah = MushafLayout.AyahReference

    private(set) var layout: MushafLayout?
    /// The words on each line of each page.
    private(set) var lines: MushafTajweedLines?
    /// Whether pages are drawn in tajweed colours rather than plain. The
    /// view keeps it in step with the reading setting.
    var showsTajweed = Storage.showsTajweedByDefault
    private(set) var loadError: MushafLoadError?
    /// The page on screen, bound to the pager's scroll position. Turning
    /// to a page makes it the last-read position.
    var scrolledPage: Int? {
        didSet {
            guard let scrolledPage, scrolledPage != oldValue else { return }
            recordLastRead(page: scrolledPage)
            resetZoom()
        }
    }
    /// Pages holding at least one bookmarked ayah.
    private(set) var bookmarkedPages: Set<Int> = []
    /// Whether the toolbar and status bar are tucked away so only the page
    /// shows. Tapping the page toggles it.
    var isChromeHidden = false
    /// Bumped when a note changes so views asking `hasNote(onPage:)` redraw.
    private(set) var noteRevision = 0
    /// How far the page on screen is zoomed in: 1 when it fits the screen.
    private(set) var zoomScale: CGFloat = 1
    /// The point of the page to keep in view when zooming in, as fractions
    /// of its width and height.
    private(set) var zoomAnchor = CGPoint(x: 0.5, y: 0.5)
    /// The reading area on screen, in global coordinates, so a double tap
    /// anywhere on a page zooms in around that spot.
    @ObservationIgnored
    var readingArea: CGRect = .zero
    /// Whether two pages show side by side, so the recitation only turns
    /// the page when it reads past both. The view keeps it current.
    @ObservationIgnored
    var showsSpread = false

    /// The ayah picked by a long press, whose actions show in a bar.
    private(set) var selectedAyah: Ayah?
    /// The ayah being recited.
    private(set) var recitingAyah: Ayah?
    private(set) var isRecitationPaused = false
    /// While an ayah's audio is being looked up.
    private(set) var isLoadingRecitation = false
    /// Set when the recitation can't be loaded, for an alert.
    var recitationFailed = false
    /// Ayahs with a bookmark or a note, marked on their pages.
    private(set) var bookmarkedAyahs: Set<Ayah> = []
    private(set) var notedAyahs: Set<Ayah> = []

    @ObservationIgnored
    private let surahNumber: Int
    @ObservationIgnored
    private let ayahNumber: Int?
    @ObservationIgnored
    private let loader: MushafLoading
    @ObservationIgnored
    private let catalog: SurahCatalog
    @ObservationIgnored
    private let store: HidayahStore
    @ObservationIgnored
    private let fonts: MushafPageFonts
    @ObservationIgnored
    private let recitation: MushafRecitationSource?
    @ObservationIgnored
    private let makeAudioPlayer: @MainActor () -> MushafAudioPlaying
    @ObservationIgnored
    private var audioPlayer: MushafAudioPlaying?
    /// Each surah's ayah audio, by ayah, once looked up.
    @ObservationIgnored
    private var audioURLs: [Int: [Int: URL]] = [:]
    @ObservationIgnored
    private var recitationTask: Task<Void, Never>?

    init(
        surahNumber: Int,
        ayahNumber: Int? = nil,
        loader: MushafLoading = BundleMushafLoader(),
        catalog: SurahCatalog = .shared,
        store: HidayahStore = .shared,
        fonts: MushafPageFonts = .shared,
        recitation: MushafRecitationSource? = nil,
        audioPlayer: @escaping @MainActor () -> MushafAudioPlaying = { MushafAudioPlayer() }
    ) {
        self.surahNumber = surahNumber
        self.ayahNumber = ayahNumber
        self.loader = loader
        self.catalog = catalog
        self.store = store
        self.fonts = fonts
        self.recitation = recitation
        self.makeAudioPlayer = audioPlayer
    }

    /// The page the reader opens on: the ayah's page when one was given,
    /// otherwise the surah's first page.
    var startPage: Int {
        guard let layout else { return 1 }
        if let ayahNumber, ayahNumber > 0 {
            return layout.page(forSurah: surahNumber, ayah: ayahNumber)
        }
        return layout.startPage(ofSurah: surahNumber)
    }

    var currentPage: Int {
        scrolledPage ?? startPage
    }

    func loadIfNeeded() {
        guard layout == nil else { return }

        do {
            let layout = try loader.layout()
            let lines = try loader.tajweedLines()
            guard lines.pageCount == layout.pageCount else {
                throw MushafLoadError.corrupt
            }
            self.lines = lines
            self.layout = layout
            loadError = nil
            scrolledPage = startPage
            refreshBookmarks()
            refreshNotes()
        } catch {
            loadError = error as? MushafLoadError ?? .corrupt
        }
    }

    func retry() {
        loadError = nil
        loadIfNeeded()
    }

    // MARK: Page text

    /// What a page needs to be drawn.
    struct PageText {
        let lines: [MushafTajweedLine]
        /// Whether each line is a surah's last.
        let endsSurah: [Bool]
        /// Pages 1 and 2 centre every line.
        let centresLines: Bool
        let bismillah: [MushafTajweedLine.Word]
    }

    /// The page's lines, or nil before they load.
    func pageText(_ page: Int) -> PageText? {
        guard let lines, let pageLines = lines.lines(onPage: page) else { return nil }
        return PageText(
            lines: pageLines,
            endsSurah: pageLines.indices.map { lines.endsSurah(page: page, line: $0) },
            centresLines: page <= 2,
            bismillah: lines.bismillahWords
        )
    }

    /// The palette pages are drawn in: tajweed colours or plain, light or
    /// dark.
    func palette(isDark: Bool) -> MushafTajweedPalette {
        MushafTajweedPalette(tajweed: showsTajweed, dark: isDark)
    }

    /// The page's font, or nil when it can't be read.
    func font(page: Int, palette: MushafTajweedPalette, size: CGFloat) -> CTFont? {
        fonts.font(page: page, palette: palette, size: size)
    }

    /// Reads the page's font off the main actor, so the navigator's
    /// thumbnails don't stall scrolling.
    func prepareFont(page: Int, palette: MushafTajweedPalette) async {
        let fonts = fonts
        await Task.detached(priority: .utility) {
            _ = fonts.font(page: page, palette: palette, size: 1)
        }.value
    }

    // MARK: Zoom
    //
    // While zoomed, the reader shows only the page or spread on screen,
    // drawn larger and scrolled around. Turning a page zooms back out.

    static let maxZoom: CGFloat = 4
    static let doubleTapZoom: CGFloat = 2.5
    /// Pinching back to within this of fitting the screen snaps to it.
    private static let snapToFit: CGFloat = 1.1

    var isZoomed: Bool {
        zoomScale > 1
    }

    /// Zooms by a pinch's `factor`, keeping `anchor` of the page in view.
    func zoom(by factor: CGFloat, around anchor: CGPoint) {
        let scale = min(max(zoomScale * factor, 1), Self.maxZoom)
        zoomAnchor = Self.clamped(anchor)
        zoomScale = scale < Self.snapToFit ? 1 : scale
    }

    /// A double tap zooms in around `point`, given in global coordinates,
    /// or back out when zoomed.
    func toggleZoom(atGlobal point: CGPoint) {
        guard !isZoomed else {
            resetZoom()
            return
        }
        let area = readingArea
        let anchor = area.width > 0 && area.height > 0
            ? CGPoint(x: (point.x - area.minX) / area.width, y: (point.y - area.minY) / area.height)
            : CGPoint(x: 0.5, y: 0.5)
        zoom(by: Self.doubleTapZoom, around: anchor)
    }

    func resetZoom() {
        guard isZoomed else { return }
        zoomScale = 1
    }

    private static func clamped(_ point: CGPoint) -> CGPoint {
        CGPoint(x: min(max(point.x, 0), 1), y: min(max(point.y, 0), 1))
    }

    // MARK: Bookmarks
    //
    // A page bookmark is an ayah bookmark on its first ayah, so it shows in
    // the Bookmarks list and opens on the same place in List mode.

    /// Re-reads bookmarks, which List mode may have changed.
    func refreshBookmarks() {
        guard let layout else { return }
        let bookmarks = store.bookmarks()
        bookmarkedPages = Set(
            bookmarks.map {
                layout.page(forSurah: $0.surahNumber, ayah: $0.numberInSurah)
            }
        )
        bookmarkedAyahs = Set(bookmarks.map { Ayah(surah: $0.surahNumber, ayah: $0.numberInSurah) })
    }

    func isBookmarked(page: Int) -> Bool {
        bookmarkedPages.contains(page)
    }

    /// Bookmarks the page's first ayah, or clears every bookmark on the page
    /// when it already has one.
    func toggleBookmark(page: Int) {
        guard let layout else { return }
        let page = layout.clampedPage(page)
        let onPage = store.bookmarks().filter {
            layout.page(forSurah: $0.surahNumber, ayah: $0.numberInSurah) == page
        }

        if onPage.isEmpty {
            let start = layout.pageStarts[page - 1]
            store.toggleBookmark(
                SurahBookmark(surahNumber: start.surah, numberInSurah: start.ayah)
            )
            AppHaptics.success()
        } else {
            onPage.forEach { store.toggleBookmark($0) }
            AppHaptics.tap()
        }
        refreshBookmarks()
    }

    // MARK: Last read

    /// The ayah a page stands for: the one the reader opened on when it is
    /// on this page, otherwise the page's first ayah.
    func readingPosition(onPage page: Int) -> (surah: Int, ayah: Int)? {
        guard let layout else { return nil }
        let page = layout.clampedPage(page)
        if let ayahNumber, ayahNumber > 0,
           layout.page(forSurah: surahNumber, ayah: ayahNumber) == page {
            return (surahNumber, ayahNumber)
        }
        let start = layout.pageStarts[page - 1]
        return (start.surah, start.ayah)
    }

    private func recordLastRead(page: Int) {
        guard let position = readingPosition(onPage: page) else { return }
        store.saveQuranLastRead(
            surahNumber: position.surah,
            numberInSurah: position.ayah
        )
    }

    // MARK: Notes
    //
    // Like a page bookmark, a page note is written on the ayah the page
    // stands for, so it shows under that ayah in List mode.

    func noteTarget(forPage page: Int) -> QuranNoteTarget? {
        guard let position = readingPosition(onPage: page) else { return nil }
        return QuranNoteTarget(
            surahNumber: position.surah,
            numberInSurah: position.ayah,
            surahName: surahName(position.surah),
            existingText: store.quranNote(
                surahNumber: position.surah,
                numberInSurah: position.ayah
            )?.text
        )
    }

    func hasNote(onPage page: Int) -> Bool {
        _ = noteRevision
        return noteTarget(forPage: page)?.existingText != nil
    }

    func saveNote(_ text: String, for target: QuranNoteTarget) {
        store.saveQuranNote(
            surahNumber: target.surahNumber,
            numberInSurah: target.numberInSurah,
            text: text
        )
        noteRevision += 1
        refreshNotes()
    }

    func deleteNote(for target: QuranNoteTarget) {
        guard let note = store.quranNote(
            surahNumber: target.surahNumber,
            numberInSurah: target.numberInSurah
        ) else { return }
        store.deleteQuranNote(id: note.id)
        noteRevision += 1
        refreshNotes()
    }

    /// Re-reads which ayahs have notes, which List mode may have changed.
    func refreshNotes() {
        notedAyahs = Set(store.quranNotes().map { Ayah(surah: $0.surahNumber, ayah: $0.numberInSurah) })
    }

    // MARK: Ayahs
    //
    // A long press on an ayah selects it, and its bookmark and note are
    // the same as in List mode.

    func select(_ ayah: Ayah) {
        selectedAyah = ayah
        AppHaptics.selection()
    }

    func clearSelection() {
        selectedAyah = nil
    }

    /// A tap on the page lets go of the selected ayah, or else shows or
    /// hides the bars.
    func tapPage() {
        if selectedAyah != nil {
            selectedAyah = nil
        } else {
            toggleChrome()
        }
    }

    /// The ayah drawn highlighted: the one selected, else the one recited.
    var highlightedAyah: Ayah? {
        selectedAyah ?? recitingAyah
    }

    func isBookmarked(_ ayah: Ayah) -> Bool {
        bookmarkedAyahs.contains(ayah)
    }

    func toggleBookmark(_ ayah: Ayah) {
        let wasBookmarked = isBookmarked(ayah)
        store.toggleBookmark(SurahBookmark(surahNumber: ayah.surah, numberInSurah: ayah.ayah))
        wasBookmarked ? AppHaptics.tap() : AppHaptics.success()
        refreshBookmarks()
    }

    func hasNote(_ ayah: Ayah) -> Bool {
        notedAyahs.contains(ayah)
    }

    func noteTarget(for ayah: Ayah) -> QuranNoteTarget {
        QuranNoteTarget(
            surahNumber: ayah.surah,
            numberInSurah: ayah.ayah,
            surahName: surahName(ayah.surah),
            existingText: store.quranNote(surahNumber: ayah.surah, numberInSurah: ayah.ayah)?.text
        )
    }

    /// "Al-Kahf · Ayah 10".
    func title(for ayah: Ayah) -> String {
        String(
            format: NSLocalizedString("quran_mushaf_ayah_title_format", comment: ""),
            surahName(ayah.surah),
            ayah.ayah
        )
    }

    // MARK: Recitation
    //
    // Plays from an ayah on through the ones after it, turning the page
    // when the recitation reads past it, in the reciter chosen in List mode.

    var isReciting: Bool {
        recitingAyah != nil
    }

    func startRecitation(from ayah: Ayah) {
        selectedAyah = nil
        audioPlayer?.stop()
        recitingAyah = ayah
        isRecitationPaused = false
        showPage(of: ayah)
        play(ayah)
    }

    /// Recites from the page's first ayah.
    func startRecitation(onPage page: Int) {
        guard let layout else { return }
        startRecitation(from: layout.pageStarts[layout.clampedPage(page) - 1])
    }

    func toggleRecitationPause() {
        guard isReciting, !isLoadingRecitation else { return }
        if isRecitationPaused {
            audioPlayer?.resume()
        } else {
            audioPlayer?.pause()
        }
        isRecitationPaused.toggle()
    }

    func stopRecitation() {
        recitationTask?.cancel()
        recitationTask = nil
        audioPlayer?.stop()
        recitingAyah = nil
        isRecitationPaused = false
        isLoadingRecitation = false
    }

    /// Moves on when an ayah's audio ends, stopping after An-Nas.
    func recitationDidFinishAyah() {
        guard let current = recitingAyah else { return }
        guard let next = ayah(after: current) else {
            stopRecitation()
            return
        }
        recitingAyah = next
        showPage(of: next)
        play(next)
    }

    private func ayah(after ayah: Ayah) -> Ayah? {
        if audioURLs[ayah.surah]?[ayah.ayah + 1] != nil {
            return Ayah(surah: ayah.surah, ayah: ayah.ayah + 1)
        }
        guard ayah.surah < MushafLayout.surahCount else { return nil }
        return Ayah(surah: ayah.surah + 1, ayah: 1)
    }

    /// Turns to the ayah's page unless it is already on screen.
    private func showPage(of ayah: Ayah) {
        guard let layout else { return }
        let page = layout.page(forSurah: ayah.surah, ayah: ayah.ayah)
        let onScreen = showsSpread ? layout.spreadPages(forPage: currentPage) : [currentPage]
        guard !onScreen.contains(page) else { return }
        scrolledPage = page
    }

    private func play(_ ayah: Ayah) {
        recitationTask?.cancel()
        recitationTask = Task { [weak self] in
            guard let self else { return }
            let urls = await self.audioURLs(forSurah: ayah.surah)
            guard !Task.isCancelled, self.recitingAyah == ayah else { return }
            guard let url = urls?[ayah.ayah] else {
                self.stopRecitation()
                self.recitationFailed = true
                return
            }
            let player = self.audioPlayer ?? self.makeAudioPlayer()
            self.audioPlayer = player
            player.play(url) { [weak self] in
                self?.recitationDidFinishAyah()
            }
        }
    }

    private func audioURLs(forSurah surah: Int) async -> [Int: URL]? {
        if let cached = audioURLs[surah] { return cached }
        guard let recitation else { return nil }

        isLoadingRecitation = true
        defer { isLoadingRecitation = false }
        guard let urls = try? await recitation.audioURLs(
            surah: surah,
            recitationId: Self.recitationId
        ), !urls.isEmpty else {
            return nil
        }
        audioURLs[surah] = urls
        return urls
    }

    /// The reciter chosen in List mode, Alafasy until one is.
    private static var recitationId: String {
        let selected: EditionResponse? = Storage.loadObject(key: .selectedRecitation)
        return selected?.identifier ?? "ar.alafasy"
    }

    func surahs(onPage page: Int) -> [Int] {
        layout?.surahs(onPage: page) ?? [surahNumber]
    }

    func juz(onPage page: Int) -> Int {
        layout?.juz(onPage: page) ?? 1
    }

    func hizb(onPage page: Int) -> Int? {
        layout?.hizb(onPage: page)
    }

    /// The quarters beginning on the page, numbered from 1.
    func quarterStarts(onPage page: Int) -> [Int] {
        layout?.quarterStarts(onPage: page) ?? []
    }

    /// "Juz 2 · Hizb 3", or just the juz when the layout has no hizb data.
    func juzAndHizbLabel(forPage page: Int) -> String {
        let juz = String(
            format: NSLocalizedString("quran_mushaf_juz_format", comment: ""),
            juz(onPage: page)
        )
        guard let hizb = hizb(onPage: page) else { return juz }
        return String(
            format: NSLocalizedString("quran_mushaf_juz_hizb_format", comment: ""),
            juz,
            hizb
        )
    }

    var juzCount: Int {
        layout?.juzStarts.count ?? 30
    }

    var pageCount: Int {
        layout?.pageCount ?? 0
    }

    func startPage(ofSurah surah: Int) -> Int {
        layout?.startPage(ofSurah: surah) ?? 1
    }

    /// The number as printed on the page, in Arabic-Indic digits.
    /// Mapped digit by digit: the "ar" locale's default numbering differs
    /// between OS versions, and the page should always match print.
    func arabicNumber(_ number: Int) -> String {
        String(String(number).unicodeScalars.map { scalar -> Character in
            guard let digit = Int(String(scalar)),
                  let arabic = Unicode.Scalar(0x0660 + digit) else {
                return Character(scalar)
            }
            return Character(arabic)
        })
    }

    // MARK: Navigation

    /// Moves to `page`, clamped to the Mushaf.
    func jump(toPage page: Int) {
        guard let layout else { return }
        scrolledPage = layout.clampedPage(page)
    }

    /// Moves to the first page of a juz.
    /// The page a juz begins on, or 1 before the layout has loaded.
    func startPage(ofJuz juz: Int) -> Int {
        layout?.startPage(ofJuz: juz) ?? 1
    }

    func jump(toJuz juz: Int) {
        guard let layout else { return }
        scrolledPage = layout.startPage(ofJuz: juz)
    }

    func jump(toSurah surah: Int) {
        guard let layout else { return }
        scrolledPage = layout.startPage(ofSurah: surah)
    }

    func toggleChrome() {
        isChromeHidden.toggle()
    }

    /// Bookmarked pages in reading order.
    var sortedBookmarkedPages: [Int] {
        bookmarkedPages.sorted()
    }

    func surahName(_ number: Int) -> String {
        catalog.surahs.first { $0.number == number }?.englishName
            ?? String(
                format: NSLocalizedString("quran_mushaf_surah_fallback", comment: ""),
                number
            )
    }

    func surahArabicName(_ number: Int) -> String {
        catalog.surahs.first { $0.number == number }?.name ?? ""
    }

    /// "Page 2": where the surah starts in the Mushaf.
    func surahStartPageLabel(_ number: Int) -> String {
        String(
            format: NSLocalizedString("quran_mushaf_page_format", comment: ""),
            startPage(ofSurah: number)
        )
    }

    /// "Page 3, Al-Baqara, Juz 1", with ", bookmarked" when it is.
    func accessibilityLabel(forPage page: Int) -> String {
        let label = String(
            format: NSLocalizedString("quran_mushaf_page_accessibility", comment: ""),
            page,
            surahs(onPage: page).map(surahName).joined(separator: ", "),
            juz(onPage: page)
        )
        guard isBookmarked(page: page) else { return label }
        return label + NSLocalizedString("quran_mushaf_bookmarked_suffix", comment: "")
    }
}
