//
//  QuranNoteEditorView.swift
//  hidayah-app
//

import SwiftUI

/// What the note editor needs to know about the ayah it writes on.
struct QuranNoteTarget: Identifiable, Hashable {
    let surahNumber: Int
    let numberInSurah: Int
    let surahName: String
    /// The ayah's Arabic, shown above the note when it is at hand.
    var arabic: String?
    /// The note already on the ayah, when there is one.
    var existingText: String?

    var id: String {
        "\(surahNumber)-\(numberInSurah)"
    }

    /// "Al-Kahf · Ayah 10"
    var title: String {
        String(
            format: NSLocalizedString("quran_note_reference_format", comment: ""),
            surahName,
            numberInSurah
        )
    }
}

/// Writes or edits the reader's note on one ayah. Pushed onto the
/// current navigation stack.
struct QuranNoteEditorView: View {
    let target: QuranNoteTarget
    let onSave: (String) -> Void
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var showingDeleteConfirmation = false
    @FocusState private var isFocused: Bool

    init(
        target: QuranNoteTarget,
        onSave: @escaping (String) -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.target = target
        self.onSave = onSave
        self.onDelete = onDelete
        _text = State(initialValue: target.existingText ?? "")
    }

    private var isEditing: Bool {
        target.existingText != nil
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmedText.isEmpty && trimmedText != target.existingText
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                AppFormHeader(
                    icon: isEditing ? "note.text" : "note.text.badge.plus",
                    title: target.title,
                    subtitle: NSLocalizedString("quran_note_editor_subtitle", comment: ""),
                    illustration: isEditing ? Illustration.noteEdit : Illustration.noteAdd
                )

                if let arabic = target.arabic, !arabic.isEmpty {
                    Text(arabic)
                        .font(.amiriRegular(size: 20))
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.trailing)
                        .lineSpacing(4)
                        .lineLimit(4)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, 4)
                }

                // Titled outside the card, like the Haid forms.
                VStack(alignment: .leading, spacing: 10) {
                    Text(NSLocalizedString("quran_note_editor_section_title", comment: ""))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.title)
                        .padding(.horizontal, 4)

                    TextField(
                        NSLocalizedString("quran_note_editor_placeholder", comment: ""),
                        text: $text,
                        axis: .vertical
                    )
                    .focused($isFocused)
                    .font(.system(size: 15))
                    .foregroundColor(.title)
                    .textInputAutocapitalization(.sentences)
                    .lineLimit(6...14)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(Color.backgroundGray)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.textGray.opacity(0.06), lineWidth: 1)
                    }
                    .accessibilityLabel(
                        NSLocalizedString("quran_note_editor_section_title", comment: "")
                    )
                }

                if isEditing {
                    AppDestructiveButton(
                        title: NSLocalizedString("quran_note_delete_button", comment: ""),
                        icon: "trash"
                    ) {
                        showingDeleteConfirmation = true
                    }
                }
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(.appBackground)
        .navigationTitle(
            NSLocalizedString(
                isEditing ? "quran_note_edit_title" : "quran_note_add_title",
                comment: ""
            )
        )
        .navigationBarTitleDisplayMode(.inline)
        // The reader screens hide the bar; the editor needs it for Back and
        // Save.
        .toolbar(.visible, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            // In the bar rather than under the note, so it stays in reach
            // above the keyboard.
            ToolbarItem(placement: .topBarTrailing) {
                Button(NSLocalizedString("quran_note_save_button", comment: "")) {
                    onSave(trimmedText)
                    dismiss()
                }
                .fontWeight(.semibold)
                .disabled(!canSave)
            }
        }
        .task {
            guard !isEditing, AutoFocus.isEnabled else { return }

            // Wait for the push animation, or the keyboard won't come up.
            try? await Task.sleep(for: .seconds(AutoFocus.delay))
            guard !Task.isCancelled else { return }
            isFocused = true
        }
        .confirmationDialog(
            NSLocalizedString("quran_note_delete_confirmation_title", comment: ""),
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(
                NSLocalizedString("quran_note_delete_button", comment: ""),
                role: .destructive
            ) {
                onDelete()
                dismiss()
            }
            Button(NSLocalizedString("quran_note_cancel_button", comment: ""), role: .cancel) {}
        }
    }
}
