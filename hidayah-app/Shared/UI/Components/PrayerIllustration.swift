//
//  PrayerIllustration.swift
//  hidayah-app
//

import SwiftUI

extension Animation {
    /// How one prayer's scene moves on to the next: long enough to watch
    /// the sun travel.
    static let prayerSceneChange = Animation.easeInOut(duration: 2)

    /// The day played from Fajr up to the next prayer when a screen opens:
    /// longer the further it goes, and after a moment so the screen has
    /// settled first.
    static func prayerSceneSweep(steps: Double) -> Animation {
        .easeInOut(duration: min(1 + steps * 0.3, 3)).delay(0.3)
    }
}

/// Shows `content` at the scene phase for `prayer`, and when the prayer
/// changes, moves the phase forward through the day instead of jumping, so
/// the sun, moon and sky travel to their new places.
///
/// With `sweepsFromFajr`, it first plays the day from Fajr up to `prayer`
/// when it appears, once.
struct PrayerSceneTimeline<Content: View>: View {
    let prayer: Prayer
    let sweepsFromFajr: Bool
    let content: (Double) -> Content

    @State private var phase: Double
    @State private var hasSwept = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        prayer: Prayer,
        sweepsFromFajr: Bool = false,
        @ViewBuilder content: @escaping (Double) -> Content
    ) {
        self.prayer = prayer
        self.sweepsFromFajr = sweepsFromFajr
        self.content = content
        _phase = State(initialValue: sweepsFromFajr ? Prayer.fajr.scenePhase : prayer.scenePhase)
    }

    var body: some View {
        PhaseAnimated(phase: phase, content: content)
            .onAppear {
                // Only the first time: coming back from a screen pushed on
                // top shouldn't replay it.
                guard sweepsFromFajr, !hasSwept else { return }
                hasSwept = true
                let target = Prayer.scenePhase(after: phase, toward: prayer)
                withAnimation(reduceMotion ? nil : .prayerSceneSweep(steps: target - phase)) {
                    phase = target
                }
            }
            .onChange(of: prayer) { _, newPrayer in
                let target = Prayer.scenePhase(after: phase, toward: newPrayer)
                withAnimation(reduceMotion ? nil : .prayerSceneChange) {
                    phase = target
                }
            }
    }
}

/// Redraws its content for every in-between phase of an animation.
private struct PhaseAnimated<Content: View>: View, Animatable {
    var phase: Double
    let content: (Double) -> Content

    nonisolated var animatableData: Double {
        get { phase }
        set { phase = newValue }
    }

    var body: some View { content(phase) }
}

/// The next prayer's scene, whose sun and sky travel to the new time when
/// the prayer changes.
struct PrayerIllustration: View {
    let prayer: Prayer
    let size: CGFloat
    /// Plays the day from Fajr up to `prayer` when it appears.
    var sweepsFromFajr = false

    var body: some View {
        PrayerSceneTimeline(prayer: prayer, sweepsFromFajr: sweepsFromFajr) { phase in
            PrayerSceneArt(phase: phase)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#Preview("Prayer scene change") {
    // Steps through the day every few seconds, as the cards do at each time.
    TimelineView(.periodic(from: .now, by: 3)) { context in
        let all = Prayer.allCases
        let step = Int(context.date.timeIntervalSinceReferenceDate / 3)
        let prayer = all[step % all.count]

        HStack(spacing: 16) {
            PrayerIllustration(prayer: prayer, size: 96)
            Text(prayer.displayName)
                .font(.title2.bold())
                .foregroundColor(.white)
                .contentTransition(.opacity)
                .animation(.prayerSceneChange, value: prayer)
            Spacer()
        }
        .padding(20)
        .background(PrayerSceneBackground(prayer: prayer))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .padding()
    }
}
