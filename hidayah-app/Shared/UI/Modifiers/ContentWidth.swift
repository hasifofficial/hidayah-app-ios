//
//  ContentWidth.swift
//  hidayah-app
//

import SwiftUI

extension View {
    /// Makes a scroll view's content report exactly the width it's offered,
    /// and passes that width on, so a screen can switch to two columns.
    ///
    /// Sections can measure a hair wider than offered (402.00000000000006
    /// on a 402pt screen, from fractional text and padding maths). The scroll
    /// view then offers that width back, the content grows by another hair,
    /// and once the excess rounds to a visible fraction the screen scrolls
    /// sideways. This stops the ratchet at the first step. It uses the
    /// offered width rather than the container's, so it still follows the
    /// sidebar on iPad and the Duo.
    func exactContentWidth(onChange: @escaping (CGFloat) -> Void = { _ in }) -> some View {
        ExactProposedWidthLayout { self }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { onChange($0) }
    }
}

enum ContentWidth {
    /// The narrowest content that splits into two columns. An unfolded Duo
    /// or an iPad has it, until the Duo's sidebar opens.
    nonisolated static let minForTwoColumns: CGFloat = 640
}

private struct ExactProposedWidthLayout: Layout {
    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let size = subviews.first?.sizeThatFits(proposal) ?? .zero
        return CGSize(width: proposal.width ?? size.width, height: size.height)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        subviews.first?.place(
            at: bounds.origin,
            proposal: ProposedViewSize(width: bounds.width, height: proposal.height)
        )
    }
}
