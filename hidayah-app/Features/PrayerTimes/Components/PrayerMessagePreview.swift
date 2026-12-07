//
//  PrayerMessagePreview.swift
//  hidayah-app
//

import SwiftUI

/// A prayer notification as it will read, drawn like one.
struct PrayerMessagePreview: View {
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image("hidayah_logo")
                .resizable()
                .scaledToFit()
                .padding(4)
                .frame(width: 38, height: 38)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.title)

                Text(message)
                    .font(.system(size: 13))
                    .foregroundColor(.title.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.backgroundGray, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.lightGreen.opacity(0.14), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}
