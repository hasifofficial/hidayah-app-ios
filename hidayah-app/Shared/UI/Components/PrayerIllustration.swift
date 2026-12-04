//
//  PrayerIllustration.swift
//  hidayah-app
//

import SwiftUI

extension Animation {
    /// How one prayer's scene moves on to the next: long enough to watch
    /// the sun travel.
    static let prayerSceneChange = Animation.easeInOut(duration: 2)
}

/// Shows `content` at the scene phase for `prayer`, and when the prayer
/// changes, moves the phase forward through the day instead of jumping, so
/// the sun, moon and sky travel to their new places.
struct PrayerSceneTimeline<Content: View>: View {
    let prayer: Prayer
    let content: (Double) -> Content

    @State private var phase: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(prayer: Prayer, @ViewBuilder content: @escaping (Double) -> Content) {
        self.prayer = prayer
        self.content = content
        _phase = State(initialValue: prayer.scenePhase)
    }

    var body: some View {
        PhaseAnimated(phase: phase, content: content)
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

    var body: some View {
        PrayerSceneTimeline(prayer: prayer) { phase in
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
