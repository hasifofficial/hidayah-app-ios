//
//  TrackerTaskDrag.swift
//  hidayah-app
//

import CoreGraphics
import Foundation

/// A task being dragged up or down its category card: the order so far, and
/// where to draw the dragged row. Rows can differ in height.
struct TrackerTaskDrag: Equatable {
    let taskID: UUID
    private(set) var order: [UUID]
    /// How far to draw the dragged row from its place in `order`.
    private(set) var offset: CGFloat = 0

    private let heights: [UUID: CGFloat]
    private let spacing: CGFloat
    private let startTop: CGFloat

    init?(taskID: UUID, order: [UUID], heights: [UUID: CGFloat], spacing: CGFloat) {
        guard order.contains(taskID) else { return nil }
        self.taskID = taskID
        self.order = order
        self.heights = heights
        self.spacing = spacing
        startTop = Self.top(of: taskID, in: order, heights: heights, spacing: spacing)
    }

    /// Follows the finger, `translation` points from where it started. The
    /// row trades places with a neighbour once it covers half of it.
    mutating func move(by translation: CGFloat) {
        guard var index = order.firstIndex(of: taskID) else { return }
        let wantedTop = startTop + translation
        let wantedBottom = wantedTop + height(taskID)

        while index + 1 < order.count,
              wantedBottom > top(of: order[index + 1]) + height(order[index + 1]) / 2 {
            order.swapAt(index, index + 1)
            index += 1
        }
        while index > 0,
              wantedTop < top(of: order[index - 1]) + height(order[index - 1]) / 2 {
            order.swapAt(index, index - 1)
            index -= 1
        }

        offset = wantedTop - top(of: taskID)
    }

    private func height(_ id: UUID) -> CGFloat {
        heights[id] ?? 0
    }

    private func top(of id: UUID) -> CGFloat {
        Self.top(of: id, in: order, heights: heights, spacing: spacing)
    }

    private static func top(
        of id: UUID,
        in order: [UUID],
        heights: [UUID: CGFloat],
        spacing: CGFloat
    ) -> CGFloat {
        order.prefix { $0 != id }.reduce(0) { $0 + (heights[$1] ?? 0) + spacing }
    }
}
