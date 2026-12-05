//
//  WatchVibrateIntervalView.swift
//  hidayah-app-watch
//

import SwiftUI

/// Picks how often free count buzzes: off, a preset, or a custom number
/// chosen with the Digital Crown.
struct WatchVibrateIntervalView: View {
    @Bindable var viewModel: TasbihViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                row(String(localized: "tasbih_vibrate_off"), interval: nil)

                ForEach(viewModel.vibrateIntervalOptions, id: \.self) { interval in
                    row(Self.everyLabel(interval), interval: interval)
                }

                NavigationLink {
                    WatchCustomVibrateIntervalView(
                        initial: viewModel.vibrateInterval ?? 33
                    ) { interval in
                        viewModel.setVibrateInterval(interval)
                        dismiss()
                    }
                } label: {
                    Text(String(localized: "tasbih_vibrate_custom"))
                }
            }
            .navigationTitle(String(localized: "tasbih_vibrate_title"))
        }
    }

    private func row(_ title: String, interval: Int?) -> some View {
        Button {
            viewModel.setVibrateInterval(interval)
            dismiss()
        } label: {
            HStack {
                Text(title)
                Spacer()
                if viewModel.vibrateInterval == interval {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.lightGreen)
                }
            }
        }
    }

    static func everyLabel(_ interval: Int) -> String {
        String(format: String(localized: "tasbih_vibrate_every_format"), interval)
    }
}

/// A Crown-driven wheel for a number the presets don't cover.
private struct WatchCustomVibrateIntervalView: View {
    let onSave: (Int) -> Void
    @State private var value: Int

    /// Ones up to 100, tens up to 1,000, then hundreds up to 10,000, so
    /// a large number is a short turn of the Crown away.
    static let values: [Int] = Array(1...100)
        + Array(stride(from: 110, through: 1000, by: 10))
        + Array(stride(from: 1100, through: 10_000, by: 100))

    init(initial: Int, onSave: @escaping (Int) -> Void) {
        self.onSave = onSave
        // Start on the listed value nearest the current one.
        let nearest = Self.values.min { abs($0 - initial) < abs($1 - initial) } ?? 33
        _value = State(initialValue: nearest)
    }

    var body: some View {
        VStack {
            Picker(String(localized: "tasbih_vibrate_title"), selection: $value) {
                ForEach(Self.values, id: \.self) { number in
                    Text("\(number)")
                        .monospacedDigit()
                        .tag(number)
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()

            Button(String(localized: "tasbih_vibrate_custom_save")) {
                onSave(value)
            }
            .tint(.lightGreen)
        }
        .navigationTitle(String(localized: "tasbih_vibrate_custom_title"))
    }
}
