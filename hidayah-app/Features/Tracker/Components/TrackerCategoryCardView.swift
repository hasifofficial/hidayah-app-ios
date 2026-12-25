//
//  TrackerCategoryCardView.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import SwiftUI

struct TrackerCategoryCardView: View {
    @Environment(TaskManager.self) private var taskManager
    @State private var isEditing = false
    @State private var drag: TrackerTaskDrag?
    @State private var rowHeights: [UUID: CGFloat] = [:]
    /// Resets itself however the drag ends, including when the system
    /// cancels it.
    @GestureState private var draggedTaskID: UUID?

    private static let rowSpacing: CGFloat = 2

    let category: Category

    private var tasks: [TaskDetails] {
        taskManager.tasks(for: category)
    }

    /// The tasks as they stand while one is being dragged.
    private var shownTasks: [TaskDetails] {
        guard let drag else { return tasks }
        return tasks.sorted {
            (drag.order.firstIndex(of: $0.id) ?? .max) < (drag.order.firstIndex(of: $1.id) ?? .max)
        }
    }

    private var completedCount: Int {
        tasks.filter(\.isCompleted).count
    }

    private var progress: Double {
        guard !tasks.isEmpty else { return 0 }
        return Double(completedCount) / Double(tasks.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.lightGreen.opacity(0.12))

                    Image(systemName: category.icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.lightGreen)
                }
                .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.title)

                    Text(
                        String(
                            format: NSLocalizedString(
                                "tracker_tasks_completed_format",
                                comment: ""
                            ),
                            completedCount,
                            tasks.count
                        )
                    )
                    .font(.system(size: 11))
                    .foregroundColor(.textGray)
                }

                Spacer(minLength: 8)

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isEditing.toggle()
                    }
                } label: {
                    Image(systemName: isEditing ? "checkmark" : "pencil")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.lightGreen)
                        .frame(width: 30, height: 30)
                        .background(Color.lightGreen.opacity(0.12))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    isEditing
                        ? NSLocalizedString("tracker_edit_done", comment: "")
                        : NSLocalizedString("tracker_edit", comment: "")
                )
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.textGray.opacity(0.14))

                    Capsule()
                        .fill(Color.lightGreen)
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 5)
            .animation(.easeInOut(duration: 0.25), value: progress)

            VStack(spacing: Self.rowSpacing) {
                ForEach(shownTasks) { task in
                    taskRow(task)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                taskManager.deleteTask(task: task)
                            } label: {
                                Label(NSLocalizedString("common_delete", comment: ""), systemImage: "trash")
                            }
                            // Red, not the app's green tint.
                            .tint(.red)
                        }
                }
            }
        }
        .padding(16)
        .background(Color.backgroundGray)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.textGray.opacity(0.06), lineWidth: 1)
        }
        .onChange(of: draggedTaskID) { _, taskID in
            if taskID == nil {
                finishDrag()
            }
        }
    }

    private func taskRow(_ task: TaskDetails) -> some View {
        let isDragged = drag?.taskID == task.id

        return HStack(spacing: 8) {
            TrackerTaskRowView(task: task, isEditing: $isEditing)

            if isEditing && tasks.count > 1 {
                dragHandle(for: task)
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            rowHeights[task.id] = height
        }
        .background {
            if isDragged {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.backgroundGray)
                    .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
                    .padding(.horizontal, -8)
            }
        }
        .offset(y: isDragged ? drag?.offset ?? 0 : 0)
        .zIndex(isDragged ? 1 : 0)
    }

    private func dragHandle(for task: TaskDetails) -> some View {
        Image(systemName: "line.3.horizontal")
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(.textGray)
            .frame(width: 44)
            .frame(minHeight: 36, maxHeight: .infinity)
            .contentShape(Rectangle())
            // Global, because the handle moves with the row it drags. High
            // priority, so the tracker does not scroll instead.
            .highPriorityGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .updating($draggedTaskID) { _, taskID, _ in
                        taskID = task.id
                    }
                    .onChanged { value in
                        continueDrag(of: task, translation: value.translation.height)
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(
                String(
                    format: NSLocalizedString("tracker_reorder_task_format", comment: ""),
                    task.name
                )
            )
            .accessibilityAction(named: Text(NSLocalizedString("tracker_move_up", comment: ""))) {
                moveTask(task, by: -1)
            }
            .accessibilityAction(named: Text(NSLocalizedString("tracker_move_down", comment: ""))) {
                moveTask(task, by: 1)
            }
    }

    private func continueDrag(of task: TaskDetails, translation: CGFloat) {
        if drag == nil {
            drag = TrackerTaskDrag(
                taskID: task.id,
                order: tasks.map(\.id),
                heights: rowHeights,
                spacing: Self.rowSpacing
            )
        }
        // A second finger on another handle does not take over.
        guard var moved = drag, moved.taskID == task.id else { return }
        moved.move(by: translation)

        if moved.order == drag?.order {
            drag = moved
        } else {
            AppHaptics.selection()
            withAnimation(.snappy(duration: 0.2)) {
                drag = moved
            }
        }
    }

    /// Saves once, when the finger lifts.
    private func finishDrag() {
        guard let drag else { return }
        withAnimation(.snappy(duration: 0.2)) {
            if let index = drag.order.firstIndex(of: drag.taskID) {
                moveTask(id: drag.taskID, to: index)
            }
            self.drag = nil
        }
    }

    private func moveTask(_ task: TaskDetails, by step: Int) {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        withAnimation(.snappy(duration: 0.2)) {
            moveTask(id: task.id, to: index + step)
        }
    }

    private func moveTask(id: UUID, to index: Int) {
        guard let current = tasks.firstIndex(where: { $0.id == id }),
              tasks.indices.contains(index),
              index != current else { return }
        taskManager.moveTasks(
            in: category,
            fromOffsets: [current],
            toOffset: index > current ? index + 1 : index
        )
    }
}
