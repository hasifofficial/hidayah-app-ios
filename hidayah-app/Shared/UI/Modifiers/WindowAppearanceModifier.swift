//
//  WindowAppearanceModifier.swift
//  hidayah-app
//

import SwiftUI
import UIKit

extension View {
    /// Keeps the hosting window to `appearance`, so sheets, alerts and
    /// UIKit screens presented from it follow along.
    func windowAppearance(_ appearance: AppAppearance) -> some View {
        background(WindowAppearanceSetter(style: appearance.userInterfaceStyle))
    }
}

extension AppAppearance {
    var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system:
            return .unspecified
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }
}

/// Sets `overrideUserInterfaceStyle` on the window it is placed in. Unlike
/// `preferredColorScheme(nil)`, going back to `.unspecified` reliably
/// returns to the device setting.
private struct WindowAppearanceSetter: UIViewRepresentable {
    let style: UIUserInterfaceStyle

    func makeUIView(context: Context) -> StyleView {
        let view = StyleView()
        view.isUserInteractionEnabled = false
        view.style = style
        return view
    }

    func updateUIView(_ uiView: StyleView, context: Context) {
        uiView.style = style
    }

    final class StyleView: UIView {
        var style: UIUserInterfaceStyle = .unspecified {
            didSet { apply() }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        private func apply() {
            guard let window, window.overrideUserInterfaceStyle != style else { return }

            window.overrideUserInterfaceStyle = style
        }
    }
}
