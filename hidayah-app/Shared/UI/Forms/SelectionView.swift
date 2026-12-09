//
//  SelectionView.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import SwiftUI

struct SelectionView: View {
    let title: String
    let items: [ItemSelector]
    let selectedValue: String?
    /// Shows a search field over the list when set, for long lists.
    var searchPrompt: String? = nil
    let onSelect: (ItemSelector) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var shownItems: [ItemSelector] {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard searchPrompt != nil, !text.isEmpty else { return items }
        return items.filter { $0.title.localizedStandardContains(text) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.gray)
                        .frame(width: 30, height: 30)
                }
                .modifier(SelectionCloseButtonStyle())

                Spacer()

                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)

                Spacer()

                Color.clear
                    .frame(width: 30, height: 30)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            if let searchPrompt {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.textGray)
                    TextField(searchPrompt, text: $query)
                        .font(.system(size: 17))
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .submitLabel(.search)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .modifier(SelectionSearchFieldStyle())
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }

            Divider()

            List(shownItems, id: \.value) { item in
                Button {
                    onSelect(item)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        Text(item.title)
                            .font(.system(size: 14))
                            .foregroundColor(.primary)

                        Spacer(minLength: 8)

                        Image(
                            systemName: item.value == selectedValue
                                ? "circle.fill"
                                : "circle"
                        )
                        .foregroundColor(
                            item.value == selectedValue
                                ? .lightGreen
                                : .textGray
                        )
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(.sheetBackground)
        }
        .background(.sheetBackground)
        .presentationBackground(.sheetBackground)
        .interactiveDismissDisabled()
    }
}

private struct SelectionCloseButtonStyle: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
        } else {
            content
                .buttonStyle(.plain)
        }
    }
}

/// Liquid Glass like the system search bar on iOS 26, a soft fill before.
private struct SelectionSearchFieldStyle: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
        }
    }
}
