//
//  TrackerListView.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import SwiftUI

struct TrackerListContentView: View {
    @Environment(TaskManager.self) private var taskManager
    @State private var showingAddCategory = false
    @State private var showingAddTask = false
    @State private var showingArrange = false
    @State private var contentWidth: CGFloat = 0

    let onOpenCalendar: () -> Void
    let onOpenAchievements: () -> Void
    let onOpenLevels: () -> Void
    let onOpenSettings: () -> Void

    private var completedCount: Int {
        taskManager.tasks.filter(\.isCompleted).count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                TrackerSummaryCardView(onSelectLevel: onOpenLevels)
                    .loadAnimation(offset: 14)

                addButtons
                    .loadAnimation(delay: 0.03)

                HStack(alignment: .firstTextBaseline) {
                    Text(
                        NSLocalizedString(
                            "tracker_today_tasks_title",
                            comment: ""
                        )
                    )
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.title)

                    Spacer()

                    Text("\(completedCount)/\(taskManager.tasks.count)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.textGray)

                    if !taskManager.tasks.isEmpty {
                        arrangeButton
                    }
                }
                .padding(.horizontal, 4)
                .padding(.top, 4)
                .loadAnimation(delay: 0.05)

                if taskManager.tasks.isEmpty {
                    emptyState
                        .loadAnimation(delay: 0.08)
                } else {
                    categoryCards
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 16)
            .exactContentWidth { contentWidth = $0 }
        }
        .background(.appBackground)
        .navigationTitle(
            NSLocalizedString("tracker_list_header_title", comment: "")
        )
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(action: onOpenCalendar) {
                    Image(systemName: "calendar")
                        .foregroundColor(.primary)
                }
                .accessibilityIdentifier("trackerCalendarButton")

                Button(action: onOpenAchievements) {
                    Image(systemName: "trophy")
                        .foregroundColor(.primary)
                }
                .accessibilityIdentifier("trackerAchievementsButton")

                Button(action: onOpenSettings) {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.primary)
                        .frame(width: 32, height: 32)
                }
            }
        }
        // Pushed screens take their environment from the navigation stack,
        // not from this view, so hand them the task manager directly.
        .navigationDestination(isPresented: $showingAddCategory) {
            AddCategoryView()
                .environment(taskManager)
        }
        .navigationDestination(isPresented: $showingAddTask) {
            AddTaskView()
                .environment(taskManager)
        }
        .navigationDestination(isPresented: $showingArrange) {
            TrackerArrangeView(taskManager: taskManager)
        }
        .onAppear {
            taskManager.loadTasks()
        }
    }

    /// The category cards in their own order: one under another, or dealt
    /// left and right into two columns where there is room.
    @ViewBuilder
    private var categoryCards: some View {
        let categories = Array(
            taskManager.allCategories()
                .filter { !taskManager.tasks(for: $0).isEmpty }
                .enumerated()
        )

        if contentWidth >= ContentWidth.minForTwoColumns, categories.count > 1 {
            HStack(alignment: .top, spacing: 16) {
                ForEach(0..<2, id: \.self) { column in
                    VStack(spacing: 16) {
                        ForEach(
                            categories.filter { $0.offset % 2 == column },
                            id: \.element.id
                        ) { index, category in
                            categoryCard(category, index: index)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        } else {
            ForEach(categories, id: \.element.id) { index, category in
                categoryCard(category, index: index)
            }
        }
    }

    private func categoryCard(_ category: Category, index: Int) -> some View {
        TrackerCategoryCardView(category: category)
            .loadAnimation(delay: min(Double(index) * 0.04, 0.35), offset: 14)
    }

    /// Add Task and Add Category, right under the summary card.
    private var addButtons: some View {
        HStack(spacing: 12) {
            AppPrimaryButton(
                title: NSLocalizedString("tracker_list_add_task", comment: ""),
                icon: "plus.circle",
                isEnabled: true
            ) {
                showingAddTask = true
            }

            AppSecondaryButton(
                title: NSLocalizedString("tracker_list_add_category", comment: ""),
                icon: "square.grid.2x2"
            ) {
                showingAddCategory = true
            }
        }
    }

    private var arrangeButton: some View {
        Button {
            showingArrange = true
        } label: {
            Label(
                NSLocalizedString("tracker_arrange_title", comment: ""),
                systemImage: "arrow.up.arrow.down"
            )
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.lightGreen)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.lightGreen.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("trackerArrangeButton")
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label {
                Text(
                    NSLocalizedString(
                        "tracker_empty_title",
                        comment: ""
                    )
                )
            } icon: {
                IllustrationImage(name: AppFeature.tracker.illustration, size: Illustration.emptyStateSize)
            }
        } description: {
            Text(
                NSLocalizedString(
                    "tracker_empty_subtitle",
                    comment: ""
                )
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}

struct TrackerListView: View {
    let taskManager: TaskManager
    let onOpenCalendar: () -> Void
    let onOpenAchievements: () -> Void
    let onOpenLevels: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        TrackerListContentView(
            onOpenCalendar: onOpenCalendar,
            onOpenAchievements: onOpenAchievements,
            onOpenLevels: onOpenLevels,
            onOpenSettings: onOpenSettings
        )
        .environment(taskManager)
    }
}
