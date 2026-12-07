//
//  RakaatGuideView.swift
//  hidayah-app
//
//  How to place the phone, one illustrated page per step, a page to try
//  the sensor, and the Apple Watch tip. Laid out like the What's New screen so the two feel the same.
//

import SwiftUI

struct RakaatGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var sensorTest: RakaatSensorTest

    init(sensorTest: RakaatSensorTest = RakaatSensorTest()) {
        _sensorTest = State(initialValue: sensorTest)
    }

    private struct Step: Identifiable {
        /// Name of the illustration in the asset catalog.
        let illustration: String
        let titleKey: String
        let bodyKey: String
        /// Shows the live sensor test in place of the illustration.
        var isSensorTest = false

        var id: String { titleKey }
    }

    private let steps = [
        Step(
            illustration: Illustration.rakaatPlacement,
            titleKey: "rakaat_how_picture_place",
            bodyKey: "rakaat_guide_place_detail"
        ),
        Step(
            illustration: Illustration.rakaatSujood,
            titleKey: "rakaat_how_picture_sujood",
            bodyKey: "rakaat_guide_sujood_detail"
        ),
        Step(
            illustration: Illustration.rakaatPhone,
            titleKey: "rakaat_guide_test_title",
            bodyKey: "rakaat_guide_test_detail",
            isSensorTest: true
        ),
        // The phone lies on the mat, so the Watch is where the cues are felt.
        Step(
            illustration: Illustration.rakaatWatch,
            titleKey: "rakaat_guide_watch_title",
            bodyKey: "rakaat_guide_watch_detail"
        )
    ]

    private var isLastPage: Bool {
        index == steps.count - 1
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            TabView(selection: $index) {
                ForEach(Array(steps.enumerated()), id: \.element.id) { offset, step in
                    page(for: step)
                        .tag(offset)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.25), value: index)

            pageDots
                .padding(.bottom, 20)

            AppPrimaryButton(
                title: NSLocalizedString(
                    isLastPage ? "rakaat_done" : "rakaat_guide_next",
                    comment: ""
                ),
                icon: isLastPage ? "checkmark" : "arrow.right",
                isEnabled: true
            ) {
                if isLastPage {
                    dismiss()
                } else {
                    index += 1
                }
            }
            .frame(maxWidth: 420)
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .background(Color.appBackground.ignoresSafeArea())
        // The sensor only runs on its own page, as it darkens the screen
        // whenever something is near.
        .onChange(of: index, initial: true) { _, index in
            if steps[index].isSensorTest {
                sensorTest.start()
            } else {
                sensorTest.stop()
            }
        }
        .onDisappear {
            sensorTest.stop()
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(NSLocalizedString("rakaat_guide_title", comment: ""))
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.title)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            Button(NSLocalizedString("rakaat_guide_skip", comment: "")) {
                dismiss()
            }
            .font(.system(size: 15, weight: .medium))
            .foregroundColor(.textGray)
            .opacity(isLastPage ? 0 : 1)
            .disabled(isLastPage)
            .accessibilityHidden(isLastPage)
        }
        .padding(.horizontal, 24)
        .padding(.top, 28)
    }

    private func page(for step: Step) -> some View {
        GeometryReader { proxy in
            ScrollView {
                pageContent(for: step)
                    // Centred when it fits; scrolls at large text sizes.
                    .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private func pageContent(for step: Step) -> some View {
        VStack(spacing: 20) {
            if step.isSensorTest {
                sensorTestStatus
            } else {
                Image(step.illustration)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 380)
                    .padding(.horizontal, 8)
                    .accessibilityHidden(true)
            }

            VStack(spacing: 10) {
                Text(NSLocalizedString(step.titleKey, comment: ""))
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.title)

                Text(NSLocalizedString(step.bodyKey, comment: ""))
                    .font(.system(size: 16))
                    .foregroundColor(.textGray)
                    .lineSpacing(3)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 420)
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Sensor test

    private var sensorTestStatus: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(sensorTestColor.opacity(sensorTest.result == .waiting ? 0.12 : 1))
                Image(systemName: sensorTestSymbol)
                    .font(.system(size: 52, weight: .semibold))
                    .foregroundColor(sensorTest.result == .waiting ? .lightGreen : .white)
                    .symbolEffect(
                        .variableColor.iterative,
                        isActive: sensorTest.result == .waiting && sensorTest.isAvailable
                    )
            }
            .frame(width: 150, height: 150)
            .accessibilityHidden(true)

            VStack(spacing: 6) {
                Text(sensorTestMessage)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.title)
                    .accessibilityIdentifier("rakaat_guide_test_status")

                if sensorTest.isAvailable, sensorTest.result != .seen {
                    Text(NSLocalizedString("rakaat_guide_test_tip", comment: ""))
                        .font(.system(size: 14))
                        .foregroundColor(.textGray)
                }
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 420)
            .accessibilityElement(children: .combine)
        }
        .animation(.easeInOut(duration: 0.25), value: sensorTest.result)
        .animation(.easeInOut(duration: 0.25), value: sensorTest.seenCount)
    }

    private var sensorTestColor: Color {
        switch sensorTest.result {
        case .waiting, .seen:
            return .lightGreen
        case .tooShort:
            return .orange
        }
    }

    private var sensorTestSymbol: String {
        guard sensorTest.isAvailable else { return "iphone.slash" }
        switch sensorTest.result {
        case .waiting:
            return "wave.3.up"
        case .seen:
            return "checkmark"
        case .tooShort:
            return "hourglass"
        }
    }

    private var sensorTestMessage: String {
        guard sensorTest.isAvailable else {
            return NSLocalizedString("rakaat_sensor_unavailable", comment: "")
        }
        switch sensorTest.result {
        case .waiting:
            return NSLocalizedString("rakaat_guide_test_waiting", comment: "")
        case .seen:
            return String(
                format: NSLocalizedString("rakaat_guide_test_seen_format", comment: ""),
                sensorTest.seenCount
            )
        case .tooShort:
            return NSLocalizedString("rakaat_guide_test_too_short", comment: "")
        }
    }

    private var pageDots: some View {
        HStack(spacing: 6) {
            ForEach(steps.indices, id: \.self) { offset in
                Capsule()
                    .fill(offset == index ? Color.lightGreen : Color.textGray.opacity(0.25))
                    .frame(width: offset == index ? 22 : 7, height: 7)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: index)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            String(
                format: NSLocalizedString("rakaat_guide_page_format", comment: ""),
                index + 1,
                steps.count
            )
        )
    }
}
