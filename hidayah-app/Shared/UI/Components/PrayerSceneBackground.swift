//
//  PrayerSceneBackground.swift
//  hidayah-app
//

import SwiftUI

/// The prayer's scene, blurred into its sky, with a shade toward the text so
/// white stays readable over a bright sun.
struct PrayerSceneBackground: View {
    let prayer: Prayer
    /// How dark the trailing edge is; darker when text reaches it.
    var trailingShade = 0.2

    var body: some View {
        ZStack {
            PrayerSky(prayer: prayer)

            // Laid over a clear colour, so the image takes the card's size
            // instead of setting it.
            Color.clear
                .overlay {
                    Image(prayer.illustration)
                        .resizable()
                        .scaledToFill()
                        .scaleEffect(1.35)
                        .blur(radius: 22)
                        .opacity(0.75)
                }
                .clipped()

            LinearGradient(
                colors: [.black.opacity(0.5), .black.opacity(trailingShade)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .accessibilityHidden(true)
    }
}
