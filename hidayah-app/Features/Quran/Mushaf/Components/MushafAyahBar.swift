//
//  MushafAyahBar.swift
//  hidayah-app
//

import SwiftUI
import UIKit

extension View {
    /// Calls `action` with where a long press landed. Before iOS 18 it
    /// fires as the finger lifts.
    @ViewBuilder
    func mushafLongPress(perform action: @escaping (CGPoint) -> Void) -> some View {
        if #available(iOS 18.0, *) {
            gesture(MushafLongPress(action: action))
        } else {
            gesture(
                LongPressGesture(minimumDuration: 0.4)
                    .sequenced(before: DragGesture(minimumDistance: 0))
                    .onEnded { value in
                        if case .second(true, let drag?) = value {
                            action(drag.startLocation)
                        }
                    }
            )
        }
    }
}

/// A long press that reports where the finger came down. UIKit's
/// recognizer waits for a still finger, so swiping pages and pinching to
/// zoom still win.
@available(iOS 18.0, *)
struct MushafLongPress: UIGestureRecognizerRepresentable {
    let action: (CGPoint) -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.4
        return recognizer
    }

    func handleUIGestureRecognizerAction(
        _ recognizer: UILongPressGestureRecognizer,
        context: Context
    ) {
        guard recognizer.state == .began else { return }
        action(context.converter.localLocation)
    }
}

/// The floating bar under the page for the selected ayah: play from it,
/// bookmark it or write a note on it.
struct MushafAyahBar: View {
    let title: String
    let isBookmarked: Bool
    let hasNote: Bool
    let onPlay: () -> Void
    let onBookmark: () -> Void
    let onNote: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 2) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.title)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.leading, 14)
                .frame(maxWidth: .infinity, alignment: .leading)

            MushafBarButton(
                systemName: "play.fill",
                label: NSLocalizedString("quran_mushaf_ayah_play", comment: ""),
                action: onPlay
            )
            MushafBarButton(
                systemName: isBookmarked ? "bookmark.fill" : "bookmark",
                label: NSLocalizedString(
                    isBookmarked ? "surah_detail_remove_bookmark_ayah" : "surah_detail_bookmark_ayah",
                    comment: ""
                ),
                action: onBookmark
            )
            MushafBarButton(
                systemName: hasNote ? "note.text" : "note.text.badge.plus",
                label: NSLocalizedString(
                    hasNote ? "surah_detail_edit_note_ayah" : "surah_detail_add_note_ayah",
                    comment: ""
                ),
                action: onNote
            )
            MushafBarButton(
                systemName: "xmark",
                label: NSLocalizedString("quran_mushaf_ayah_close", comment: ""),
                tint: .textGray,
                action: onClose
            )
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: 420)
        .modifier(MushafBarBackground())
        .padding(.horizontal, 16)
    }
}

/// The floating bar while the recitation plays: the ayah being read, pause
/// and stop.
struct MushafRecitationBar: View {
    let title: String
    let isPaused: Bool
    let isLoading: Bool
    let onPauseResume: () -> Void
    let onStop: () -> Void

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "waveform")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.lightGreen)
                .symbolEffect(.variableColor.iterative, isActive: !isPaused && !isLoading)
                .padding(.leading, 14)
                .accessibilityHidden(true)

            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.title)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.leading, 6)
                .frame(maxWidth: .infinity, alignment: .leading)

            if isLoading {
                ProgressView()
                    .frame(width: 44, height: 44)
            } else {
                MushafBarButton(
                    systemName: isPaused ? "play.fill" : "pause.fill",
                    label: NSLocalizedString(
                        isPaused ? "quran_mushaf_recitation_resume" : "quran_mushaf_recitation_pause",
                        comment: ""
                    ),
                    action: onPauseResume
                )
            }
            MushafBarButton(
                systemName: "stop.fill",
                label: NSLocalizedString("quran_mushaf_recitation_stop", comment: ""),
                action: onStop
            )
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: 420)
        .modifier(MushafBarBackground())
        .padding(.horizontal, 16)
    }
}

private struct MushafBarButton: View {
    let systemName: String
    let label: String
    var tint: Color = .lightGreen
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(tint)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
