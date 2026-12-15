//
//  ReadingSettingsView.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import SwiftUI

struct ReadingSettingsView: View {
    /// Whose settings these are. The Quran also offers the List / Mushaf
    /// choice, notes and tajweed colours.
    let book: ReadingBook

    @AppStorage(
        Storage.StorageKey.quranReadingMode.rawValue,
        store: Storage.userDefaults
    ) private var readingMode = QuranReadingMode.list

    @AppStorage(
        Storage.StorageKey.mushafShowsSpread.rawValue,
        store: Storage.userDefaults
    ) private var showsSpread = true

    @AppStorage(
        Storage.StorageKey.mushafScrollsVertically.rawValue,
        store: Storage.userDefaults
    ) private var scrollsVertically = false

    @AppStorage private var arabicFontSize: Double
    @AppStorage private var showTranslation: Bool

    @AppStorage(
        Storage.StorageKey.quranShowNotes.rawValue,
        store: Storage.userDefaults
    ) private var showNotes = true

    @AppStorage(
        Storage.StorageKey.quranShowTajweed.rawValue,
        store: Storage.userDefaults
    ) private var showTajweed = Storage.showsTajweedByDefault

    @Environment(\.dismiss) private var dismiss

    init(book: ReadingBook) {
        self.book = book
        _arabicFontSize = AppStorage(
            wrappedValue: ReadingBook.defaultArabicFontSize,
            book.arabicFontSizeKey.rawValue,
            store: Storage.userDefaults
        )
        _showTranslation = AppStorage(
            wrappedValue: ReadingBook.showsTranslationByDefault,
            book.showTranslationKey.rawValue,
            store: Storage.userDefaults
        )
    }

    private var showsReadingMode: Bool {
        book == .quran
    }

    /// The Arabic text sizes on offer, in points, up to large print for
    /// reading at arm's length or with low vision.
    static let arabicFontSizes: ClosedRange<Double> = 16...60

    /// Al-'Asr 2 as the `quran-tajweed` edition marks it.
    private static let previewTajweed = TajweedText(
        markup: "إِ[g[نّ]َ [h:7137[ٱ]لْإِ[f:5969[نس]َ[n[ـٰ]نَ لَفِى خُسْرٍ"
    )

    /// Tajweed colours apply to the Quran only, where the reading mode
    /// choice is offered.
    private var showsTajweedOption: Bool {
        showsReadingMode
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if showsReadingMode {
                        readingModeCard
                    }

                    if isMushaf {
                        mushafTajweedCard

                        Text(NSLocalizedString("quran_reading_mushaf_note", comment: ""))
                            .font(.system(size: 13))
                            .foregroundColor(.textGray)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        settingsCard
                            .disabled(true)
                            .opacity(0.4)
                    } else {
                        previewCard
                        settingsCard
                    }
                }
                .padding(16)
            }
            .background(.appBackground)
            .navigationTitle(
                NSLocalizedString(
                    "quran_reading_settings_title",
                    comment: ""
                )
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(
                        NSLocalizedString(
                            "quran_reading_reset",
                            comment: ""
                        )
                    ) {
                        arabicFontSize = ReadingBook.defaultArabicFontSize
                        showTranslation = ReadingBook.showsTranslationByDefault
                        guard book == .quran else { return }

                        showNotes = true
                        showTajweed = Storage.showsTajweedByDefault
                        readingMode = .list
                        showsSpread = true
                        scrollsVertically = false
                    }
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(
                        NSLocalizedString(
                            "quran_reading_done",
                            comment: ""
                        )
                    ) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(.lightGreen)
                }
            }
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(
                NSLocalizedString(
                    "quran_reading_preview_title",
                    comment: ""
                )
            )
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(.textGray)
            .textCase(.uppercase)

            // One ayah, long enough to judge the text size. Its height is
            // capped, scrolling inside at large print, so the slider below
            // stays put while it is dragged.
            ViewThatFits(in: .vertical) {
                samplePreviewAyah
                ScrollView { samplePreviewAyah }
                    .scrollBounceBehavior(.basedOnSize)
            }
            .frame(maxHeight: Self.previewMaxHeight)
            .background(Color.backgroundGray)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.textGray.opacity(0.06), lineWidth: 1)
            }
        }
    }

    /// The tallest the preview grows before it scrolls.
    static let previewMaxHeight: CGFloat = 240

    private var samplePreviewAyah: some View {
        previewAyah(
            number: 2,
            arabic: "إِنَّ ٱلْإِنسَٰنَ لَفِى خُسْرٍ",
            translation: "Indeed, mankind is in loss."
        )
    }

    private func previewAyah(
        number: Int,
        arabic: String,
        translation: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                ZStack {
                    Image(systemName: "seal.fill")
                        .font(.system(size: 30))
                        .foregroundColor(.lightGreen)

                    Text("\(number)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                }

                Spacer(minLength: 8)

                previewAction(icon: "square.and.arrow.up")
                previewAction(icon: "play.fill")
                previewAction(icon: "bookmark")
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            previewArabic(arabic)
                .foregroundColor(.primary)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .lineSpacing(6)
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .animation(.easeInOut(duration: 0.15), value: arabicFontSize)

            if showTranslation {
                Text(translation)
                    .font(.system(size: 15))
                    .foregroundColor(.primary)
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
            }

            if book == .quran && showNotes {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "note.text")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.lightGreen)
                        .padding(.top, 2)

                    Text(NSLocalizedString("quran_reading_preview_note", comment: ""))
                        .font(.system(size: 14))
                        .foregroundColor(.title)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(12)
                .background {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.lightGreen.opacity(0.10))
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }
        }
        .padding(.bottom, 16)
        .padding(.top, 6)
    }

    private func previewArabic(_ arabic: String) -> Text {
        let font = Font.kitabRegular(size: CGFloat(arabicFontSize))
        if showsTajweedOption && showTajweed {
            return Text(Self.previewTajweed.attributed(font: font))
        }
        return Text(arabic).font(font)
    }

    private func previewAction(icon: String) -> some View {
        Image(systemName: icon)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.lightGreen)
            .frame(width: 30, height: 30)
            .background(Color.appBackground.opacity(0.7))
            .clipShape(Circle())
    }

    /// Mushaf pages are images, so the text settings don't apply to them.
    private var isMushaf: Bool {
        showsReadingMode && readingMode == .mushaf
    }

    private var readingModeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(NSLocalizedString("quran_reading_mode_title", comment: ""))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.title)

            Picker(
                NSLocalizedString("quran_reading_mode_title", comment: ""),
                selection: $readingMode
            ) {
                ForEach(QuranReadingMode.allCases, id: \.self) { mode in
                    Text(NSLocalizedString(mode.titleKey, comment: ""))
                        .tag(mode)
                }
            }
            .pickerStyle(.segmented)

            if readingMode == .mushaf {
                Divider()
                    .overlay(Color.textGray.opacity(0.08))
                    .padding(.vertical, 6)

                Text(NSLocalizedString("quran_mushaf_page_turning_title", comment: ""))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.title)

                Picker(
                    NSLocalizedString("quran_mushaf_page_turning_title", comment: ""),
                    selection: $scrollsVertically
                ) {
                    Text(NSLocalizedString("quran_mushaf_swipe", comment: ""))
                        .tag(false)
                    Text(NSLocalizedString("quran_mushaf_scroll", comment: ""))
                        .tag(true)
                }
                .pickerStyle(.segmented)

                Text(NSLocalizedString("quran_mushaf_page_turning_note", comment: ""))
                    .font(.system(size: 12))
                    .foregroundColor(.textGray)
                    .fixedSize(horizontal: false, vertical: true)

                Divider()
                    .overlay(Color.textGray.opacity(0.08))
                    .padding(.vertical, 6)

                Text(NSLocalizedString("quran_mushaf_wide_title", comment: ""))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.title)

                Picker(
                    NSLocalizedString("quran_mushaf_wide_title", comment: ""),
                    selection: $showsSpread
                ) {
                    Text(NSLocalizedString("quran_mushaf_two_pages", comment: ""))
                        .tag(true)
                    Text(NSLocalizedString("quran_mushaf_one_page", comment: ""))
                        .tag(false)
                }
                .pickerStyle(.segmented)

                Text(NSLocalizedString("quran_mushaf_wide_note", comment: ""))
                    .font(.system(size: 12))
                    .foregroundColor(.textGray)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(Color.backgroundGray)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    /// Mushaf pages take tajweed colours too, so the toggle stays usable
    /// while the text settings are greyed out.
    private var mushafTajweedCard: some View {
        tajweedRow
            .background(Color.backgroundGray)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.textGray.opacity(0.06), lineWidth: 1)
        }
    }

    private var tajweedRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "paintpalette")
                    .font(.system(size: 17))
                    .foregroundColor(.primary)
                    .frame(width: 28)

                Text(NSLocalizedString("quran_reading_show_tajweed", comment: ""))
                    .font(.system(size: 14))
                    .foregroundColor(.title)

                Spacer()

                Toggle("", isOn: $showTajweed)
                    .labelsHidden()
                    .tint(.lightGreen)
            }

            if showTajweed {
                TajweedLegendView(includesHeavyLetters: isMushaf)
                    .padding(.leading, 36)
            }
        }
        .padding(16)
    }

    private var settingsCard: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(
                        NSLocalizedString(
                            "quran_reading_arabic_size",
                            comment: ""
                        )
                    )
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.title)

                    Spacer()

                    Text(
                        String(
                            format: NSLocalizedString("quran_font_size_value_format", comment: ""),
                            Int(arabicFontSize)
                        )
                    )
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.lightGreen)
                }

                HStack(spacing: 8) {
                    Image(systemName: "textformat.size.smaller")
                        .font(.system(size: 13))
                        .foregroundColor(.textGray)

                    Slider(
                        value: $arabicFontSize,
                        in: Self.arabicFontSizes,
                        step: 1
                    )
                    .tint(.lightGreen)

                    Image(systemName: "textformat.size.larger")
                        .font(.system(size: 15))
                        .foregroundColor(.textGray)
                }
            }
            .padding(16)

            Divider()
                .overlay(Color.textGray.opacity(0.08))
                .padding(.horizontal, 16)

            HStack(spacing: 8) {
                Image(systemName: "character.book.closed")
                    .font(.system(size: 17))
                    .foregroundColor(.primary)
                    .frame(width: 28)

                Text(
                    NSLocalizedString(
                        "quran_reading_show_translation",
                        comment: ""
                    )
                )
                .font(.system(size: 14))
                .foregroundColor(.title)

                Spacer()

                Toggle("", isOn: $showTranslation)
                    .labelsHidden()
                    .tint(.lightGreen)
            }
            .padding(16)

            if book == .quran {
                Divider()
                    .overlay(Color.textGray.opacity(0.08))
                    .padding(.horizontal, 16)

                // Hides the note cards under each ayah. The note button stays,
                // so notes can still be opened and written.
                HStack(spacing: 8) {
                    Image(systemName: "note.text")
                        .font(.system(size: 17))
                        .foregroundColor(.primary)
                        .frame(width: 28)

                    Text(NSLocalizedString("quran_reading_show_notes", comment: ""))
                        .font(.system(size: 14))
                        .foregroundColor(.title)

                    Spacer()

                    Toggle("", isOn: $showNotes)
                        .labelsHidden()
                        .tint(.lightGreen)
                }
                .padding(16)
            }

            if showsTajweedOption && !isMushaf {
                Divider()
                    .overlay(Color.textGray.opacity(0.08))
                    .padding(.horizontal, 16)

                tajweedRow
            }
        }
        .background(Color.backgroundGray)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.textGray.opacity(0.06), lineWidth: 1)
        }
    }
}
