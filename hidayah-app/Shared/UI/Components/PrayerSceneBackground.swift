//
//  PrayerSceneBackground.swift
//  hidayah-app
//

import SwiftUI

/// The prayer's scene, blurred into its sky, with a shade toward the text so
/// white stays readable over a bright sun. Moves on with the scene when the
/// prayer changes.
struct PrayerSceneBackground: View {
    let prayer: Prayer
    /// How dark the trailing edge is; darker when text reaches it.
    var trailingShade = 0.2
    /// Plays the day from Fajr up to `prayer` when it appears.
    var sweepsFromFajr = false

    var body: some View {
        ZStack {
            PrayerSceneTimeline(prayer: prayer, sweepsFromFajr: sweepsFromFajr) { phase in
                scene(at: phase)
            }

            LinearGradient(
                colors: [.black.opacity(0.5), .black.opacity(trailingShade)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .accessibilityHidden(true)
    }

    private func scene(at phase: Double) -> some View {
        ZStack {
            LinearGradient(
                colors: PrayerSceneStyle.at(phase).card.map(\.color),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Laid over a clear colour, so the scene takes the card's size
            // instead of setting it.
            Color.clear
                .overlay {
                    PrayerSceneArt(phase: phase)
                        .aspectRatio(1, contentMode: .fill)
                        .scaleEffect(1.35)
                        .blur(radius: 22)
                        .opacity(0.75)
                }
                .clipped()
        }
    }
}
