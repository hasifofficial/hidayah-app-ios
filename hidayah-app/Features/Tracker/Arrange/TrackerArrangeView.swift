//
//  TrackerArrangeView.swift
//  hidayah-app
//

import SwiftUI

/// Drag categories into the order the tracker shows them. Tasks are dragged
/// on their category's card instead.
struct TrackerArrangeView: View {
    let taskManager: TaskManager

    var body: some View {
        List {
            Text(NSLocalizedString("tracker_arrange_categories_note", comment: ""))
                .font(.system(size: 12))
                .foregroundColor(.textGray)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .settingsListRow()

            ForEach(taskManager.allCategories()) { category in
                categoryRow(category)
                    // Keeps the list's insets, so the drag handles line up.
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            .onMove(perform: taskManager.moveCategories(fromOffsets:toOffset:))
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(.sheetBackground)
        .environment(\.editMode, .constant(.active))
        .navigationTitle(NSLocalizedString("tracker_arrange_title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func categoryRow(_ category: Category) -> some View {
        HStack(spacing: 12) {
            Image(systemName: category.icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.lightGreen)
                .frame(width: 28)

            Text(category.name)
                .font(.system(size: 14))
                .foregroundColor(.primary)
        }
        .accessibilityElement(children: .combine)
    }
}
