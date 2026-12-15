//
//  MushafView.swift
//  hidayah-app
//

import SwiftUI

/// The Quran as Mushaf pages, framed like a printed copy and swiped right
/// to left. On a wide screen, such as an unfolded iPhone Duo or an iPad in
/// landscape, it shows two pages side by side like an open book. Readers
/// can also scroll the pages one under another.
///
/// The page has the screen to itself: a floating bar replaces the
/// navigation and tab bars, and tapping the page hides it.
struct MushafView: View {
    /// A spread needs room for two readable pages: at least 600 points
    /// across (an unfolded iPhone Duo is about 700), on a screen not much
    /// taller than wide. A phone held upright keeps one page.
    nonisolated static func showsSpread(in size: CGSize) -> Bool {
        size.height > 0 && size.width >= 600 && size.width / size.height >= 0.6
    }

    /// Room kept free above the page for the floating bar. When the bar
    /// hides, the page grows into it.
    static let toolbarReserve: CGFloat = 60

    @Bindable var viewModel: MushafViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showingReadingSettings = false
    @State private var showingNavigator = false
    @State private var noteTarget: QuranNoteTarget?
    @State private var showingTajweedGuide = false
    /// The pinch under way, as a factor of the current zoom.
    @GestureState private var pinch: CGFloat = 1
    /// Where the pinch began, as fractions of the reading area.
    @State private var pinchAnchor: UnitPoint = .center
    /// Where the zoomed page's top-left corner sits in its scroll view, to
    /// find the point of the page under a pinch.
    @State private var zoomedOrigin: CGPoint = .zero

    @AppStorage(
        Storage.StorageKey.mushafShowsSpread.rawValue,
        store: Storage.userDefaults
    ) private var allowsSpread = true

    @AppStorage(
        Storage.StorageKey.mushafScrollsVertically.rawValue,
        store: Storage.userDefaults
    ) private var scrollsVertically = false

    @AppStorage(
        Storage.StorageKey.quranShowTajweed.rawValue,
        store: Storage.userDefaults
    ) private var showTajweed = Storage.showsTajweedByDefault

    var body: some View {
        GeometryReader { screen in
            let isSpread = !scrollsVertically
                && allowsSpread
                && Self.showsSpread(in: screen.size)

            ZStack(alignment: .top) {
                content(isSpread: isSpread)
                    .padding(.top, hidesChrome ? 0 : Self.toolbarReserve)
                    .onChange(of: isSpread, initial: true) { _, isSpread in
                        viewModel.showsSpread = isSpread
                    }

                if !hidesChrome {
                    toolbar(isSpread: isSpread)
                        .padding(.top, 8)
                        // Centred over the spread, which ignores side insets:
                        // the full-width frame lets it reach past them.
                        .frame(maxWidth: .infinity)
                        .ignoresSafeArea(.container, edges: isSpread ? .horizontal : [])
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .overlay(alignment: .bottom) {
                ayahBar
                    .padding(.bottom, 12)
                    .animation(.easeInOut(duration: 0.2), value: viewModel.selectedAyah)
                    .animation(.easeInOut(duration: 0.2), value: viewModel.recitingAyah == nil)
            }
            .background(isSpread ? MushafSpreadView.canvas : Color.appBackground)
        }
        .navigationTitle(
            viewModel.surahs(onPage: viewModel.currentPage)
                .map(viewModel.surahName)
                .joined(separator: " · ")
        )
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .statusBarHidden(hidesChrome)
        .sheet(isPresented: $showingReadingSettings) {
            ReadingSettingsView(showsReadingMode: true)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .navigationDestination(item: $noteTarget) { target in
            QuranNoteEditorView(
                target: target,
                onSave: { viewModel.saveNote($0, for: target) },
                onDelete: { viewModel.deleteNote(for: target) }
            )
        }
        .sheet(isPresented: $showingNavigator) {
            MushafNavigatorSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingTajweedGuide) {
            TajweedGuideView(includesHeavyLetters: true)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            viewModel.showsTajweed = showTajweed
            viewModel.loadIfNeeded()
            viewModel.refreshBookmarks()
        }
        .onChange(of: showTajweed) { _, isOn in
            viewModel.showsTajweed = isOn
        }
        .onDisappear {
            viewModel.stopRecitation()
            viewModel.clearSelection()
        }
        .alert(
            NSLocalizedString("quran_mushaf_recitation_failed_title", comment: ""),
            isPresented: $viewModel.recitationFailed
        ) {
            Button(NSLocalizedString("common_ok", comment: ""), role: .cancel) {}
        } message: {
            Text(NSLocalizedString("quran_mushaf_recitation_failed", comment: ""))
        }
    }

    /// The selected ayah's actions, or the recitation's controls while it
    /// plays.
    @ViewBuilder
    private var ayahBar: some View {
        if let ayah = viewModel.selectedAyah {
            MushafAyahBar(
                title: viewModel.title(for: ayah),
                isBookmarked: viewModel.isBookmarked(ayah),
                hasNote: viewModel.hasNote(ayah),
                onPlay: { viewModel.startRecitation(from: ayah) },
                onBookmark: { viewModel.toggleBookmark(ayah) },
                onNote: {
                    noteTarget = viewModel.noteTarget(for: ayah)
                    viewModel.clearSelection()
                },
                onClose: { viewModel.clearSelection() }
            )
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else if let ayah = viewModel.recitingAyah {
            MushafRecitationBar(
                title: viewModel.title(for: ayah),
                isPaused: viewModel.isRecitationPaused,
                isLoading: viewModel.isLoadingRecitation,
                onPauseResume: { viewModel.toggleRecitationPause() },
                onStop: { viewModel.stopRecitation() }
            )
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    /// VoiceOver users keep the bar: there is no page to tap.
    private var hidesChrome: Bool {
        viewModel.isChromeHidden && !voiceOverEnabled
    }

    @ViewBuilder
    private func content(isSpread: Bool) -> some View {
        if let layout = viewModel.layout {
            GeometryReader { geometry in
                Group {
                    if viewModel.isZoomed {
                        zoomedPage(layout, size: geometry.size, isSpread: isSpread)
                    } else if scrollsVertically {
                        verticalPager(layout, size: geometry.size)
                    } else if isSpread && turnsLikeABook {
                        bookPager(layout, size: geometry.size)
                    } else if isSpread {
                        spreadPager(layout, size: geometry.size)
                    } else {
                        pagePager(layout, size: geometry.size)
                    }
                }
                // Follows the fingers while pinching; the page is redrawn
                // at its new size when they lift, so the text stays sharp.
                .scaleEffect(livePinch, anchor: pinchAnchor)
                .simultaneousGesture(pinchGesture(viewport: geometry.size))
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                    viewModel.readingArea = $0
                }
            }
            .clipped()
            // A spread spans the whole width, past side insets such as an
            // unfolded iPhone Duo's camera, so the book sits exactly in the
            // middle and the next spread doesn't peek in.
            .ignoresSafeArea(.container, edges: isSpread ? .horizontal : [])
        } else if viewModel.loadError != nil {
            errorState
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: Zoom

    /// The pinch's scale on top of the current zoom, held within the zoom
    /// range give or take a little stretch.
    private var livePinch: CGFloat {
        let zoom = viewModel.zoomScale
        let target = min(max(zoom * pinch, 0.85), MushafViewModel.maxZoom * 1.1)
        return target / zoom
    }

    private func pinchGesture(viewport: CGSize) -> some Gesture {
        MagnifyGesture()
            .updating($pinch) { value, state, _ in
                state = value.magnification
            }
            .onChanged { value in
                pinchAnchor = value.startAnchor
            }
            .onEnded { value in
                let anchor = pageAnchor(for: value.startAnchor, viewport: viewport)
                withAnimation(.easeOut(duration: 0.2)) {
                    viewModel.zoom(by: value.magnification, around: anchor)
                }
            }
    }

    /// The point of the page under `anchor` of the screen, as fractions of
    /// the page: the same point until zoomed, then wherever the page has
    /// been scrolled to.
    private func pageAnchor(for anchor: UnitPoint, viewport: CGSize) -> CGPoint {
        let zoom = viewModel.zoomScale
        guard zoom > 1, viewport.width > 0, viewport.height > 0 else {
            return CGPoint(x: anchor.x, y: anchor.y)
        }
        return CGPoint(
            x: (anchor.x * viewport.width - zoomedOrigin.x) / (viewport.width * zoom),
            y: (anchor.y * viewport.height - zoomedOrigin.y) / (viewport.height * zoom)
        )
    }

    /// The page or spread on screen drawn larger, scrolled in both
    /// directions. Zooming back out returns to the pager.
    private func zoomedPage(_ layout: MushafLayout, size: CGSize, isSpread: Bool) -> some View {
        let zoom = viewModel.zoomScale
        let zoomedSize = CGSize(width: size.width * zoom, height: size.height * zoom)
        let page = viewModel.currentPage

        return ScrollView([.horizontal, .vertical]) {
            Group {
                if isSpread {
                    MushafSpreadView(
                        pages: layout.spreadPages(forPage: page),
                        size: zoomedSize,
                        viewModel: viewModel
                    )
                    // Lays the first page on the right, as the pagers do.
                    .environment(\.layoutDirection, .rightToLeft)
                } else {
                    MushafFramedPage(page: page, size: zoomedSize, viewModel: viewModel)
                }
            }
            .frame(width: zoomedSize.width, height: zoomedSize.height)
            .onGeometryChange(for: CGPoint.self) { $0.frame(in: .named(Self.zoomSpace)).origin } action: {
                zoomedOrigin = $0
            }
        }
        .coordinateSpace(.named(Self.zoomSpace))
        .defaultScrollAnchor(
            UnitPoint(x: viewModel.zoomAnchor.x, y: viewModel.zoomAnchor.y)
        )
        .scrollIndicators(.hidden)
        .background(isSpread ? MushafSpreadView.canvas : Color.appBackground)
        // A new zoom starts afresh, scrolled to its anchor.
        .id(zoom)
        .environment(\.layoutDirection, .leftToRight)
    }

    private static let zoomSpace = "MushafZoom"

    private func pagePager(_ layout: MushafLayout, size: CGSize) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(1...layout.pageCount, id: \.self) { page in
                    MushafFramedPage(
                        page: page,
                        size: size,
                        viewModel: viewModel
                    )
                    .frame(width: size.width, height: size.height)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $viewModel.scrolledPage)
        .scrollIndicators(.hidden)
        // A scroll view draws into side insets, which let the next page
        // peek in beside an unfolded iPhone Duo's camera.
        .clipped()
        // Page 1 on the right, swiping left to read on.
        .environment(\.layoutDirection, .rightToLeft)
    }

    /// Spreads turn with a page curl, except with VoiceOver, whose
    /// three-finger swipe moves the sliding pager, and with Reduce Motion.
    nonisolated static func turnsLikeABook(voiceOverEnabled: Bool, reduceMotion: Bool) -> Bool {
        !voiceOverEnabled && !reduceMotion
    }

    private var turnsLikeABook: Bool {
        Self.turnsLikeABook(voiceOverEnabled: voiceOverEnabled, reduceMotion: reduceMotion)
    }

    /// The open book on its desk, the leaves turning over the spine.
    private func bookPager(_ layout: MushafLayout, size: CGSize) -> some View {
        let padding = MushafSpreadView.canvasPadding
        let bookSize = CGSize(
            width: max(size.width - 2 * padding, 0),
            height: max(size.height - 2 * padding, 0)
        )

        return MushafBookPager(
            layout: layout,
            spreadStart: layout.spreadStart(forPage: viewModel.currentPage),
            bookSize: bookSize,
            viewModel: viewModel
        )
        .frame(width: bookSize.width, height: bookSize.height)
        .frame(width: size.width, height: size.height)
        .environment(\.layoutDirection, .leftToRight)
    }

    /// One spread per screen, the odd page on the right. The scroll position
    /// is the spread's first page, so folding back to one page keeps the
    /// place.
    private func spreadPager(_ layout: MushafLayout, size: CGSize) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(layout.spreadStarts, id: \.self) { start in
                    MushafSpreadView(
                        pages: layout.spreadPages(forPage: start),
                        size: size,
                        viewModel: viewModel
                    )
                    .frame(width: size.width, height: size.height)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(
            id: Binding(
                get: { viewModel.scrolledPage.map(layout.spreadStart(forPage:)) },
                set: { viewModel.scrolledPage = $0 }
            )
        )
        .scrollIndicators(.hidden)
        .environment(\.layoutDirection, .rightToLeft)
    }

    /// Pages one under another, each as wide as the screen allows.
    private func verticalPager(_ layout: MushafLayout, size: CGSize) -> some View {
        let width = min(size.width, Self.maxScrollingPageWidth)
        let pageSize = CGSize(
            width: width,
            height: MushafPageMetrics.height(forWidth: width)
        )

        return ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
                ForEach(1...layout.pageCount, id: \.self) { page in
                    MushafFramedPage(
                        page: page,
                        size: pageSize,
                        viewModel: viewModel
                    )
                    .frame(width: size.width, height: pageSize.height)
                }
            }
            .scrollTargetLayout()
        }
        .scrollPosition(id: $viewModel.scrolledPage, anchor: .top)
        .scrollIndicators(.automatic)
    }

    /// Wider pages than this are taller than any screen; on an iPad the
    /// page stays a readable size and centres.
    static let maxScrollingPageWidth: CGFloat = 620

    private func toolbar(isSpread: Bool) -> some View {
        let pages = isSpread
            ? (viewModel.layout?.spreadPages(forPage: viewModel.currentPage) ?? [viewModel.currentPage])
            : [viewModel.currentPage]

        return MushafToolbar(
            pageLabel: pageLabel(pages),
            detailLabel: viewModel.juzAndHizbLabel(forPage: pages.first ?? viewModel.currentPage),
            onBack: { dismiss() },
            onOpenNavigator: { showingNavigator = true },
            hasNote: viewModel.hasNote(onPage: viewModel.currentPage),
            onOpenNote: { noteTarget = viewModel.noteTarget(forPage: viewModel.currentPage) },
            onOpenTajweedGuide: showTajweed ? { showingTajweedGuide = true } : nil,
            onOpenSettings: { showingReadingSettings = true }
        )
    }

    private func pageLabel(_ pages: [Int]) -> String {
        guard pages.count == 2 else {
            return String(
                format: NSLocalizedString("quran_mushaf_page_of_format", comment: ""),
                pages.first ?? viewModel.currentPage,
                viewModel.pageCount
            )
        }
        return String(
            format: NSLocalizedString("quran_mushaf_spread_format", comment: ""),
            pages[0],
            pages[1]
        )
    }

    private var errorState: some View {
        VStack(spacing: 16) {
            ZStack {
                MushafStarShape()
                    .stroke(Color.lightGreen, lineWidth: 1.5)
                    .frame(width: 64, height: 64)

                Image(systemName: "book.closed")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.lightGreen)
            }
            .accessibilityHidden(true)

            Text(NSLocalizedString("quran_mushaf_load_error", comment: ""))
                .font(.system(size: 15))
                .foregroundColor(.title)
                .multilineTextAlignment(.center)

            AppPrimaryButton(
                title: NSLocalizedString("quran_mushaf_retry", comment: ""),
                icon: "arrow.clockwise",
                isEnabled: true
            ) {
                viewModel.retry()
            }
            .frame(maxWidth: 220)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}

