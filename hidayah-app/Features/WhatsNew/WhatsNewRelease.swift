//
//  WhatsNewRelease.swift
//  hidayah-app
//
//  The features a release introduces, and whether the reader has seen them.
//

import Foundation
import SwiftUI
import UIKit

struct WhatsNewFeature: Identifiable, Equatable {
    /// Name of the illustration in the asset catalog. Empty for a config
    /// page that only has an image URL.
    let illustration: String
    /// A localization key, or the text itself for pages from the config.
    let titleKey: String
    /// A localization key, or the text itself for pages from the config.
    let bodyKey: String
    /// The illustration hosted by the backend, from the config's
    /// `imageUrl`. Preferred over `illustration` once it has loaded.
    var imageURL: URL? = nil
    /// The dark mode version, from `imageUrlDark`. `imageURL` is used in
    /// dark mode too when it's missing.
    var darkImageURL: URL? = nil

    var id: String {
        [illustration, imageURL?.absoluteString ?? "", titleKey].joined(separator: "|")
    }

    /// The hosted illustration to show in `colorScheme`, if there is one.
    func imageURL(for colorScheme: ColorScheme) -> URL? {
        colorScheme == .dark ? darkImageURL ?? imageURL : imageURL
    }
}

struct WhatsNewRelease: Equatable {
    /// Compared with what the reader last saw, so each release shows once.
    let version: String
    let features: [WhatsNewFeature]

    /// Shown when the config has no `iosWhatsNewPagesConfig`: one general
    /// "performance and bug fixes" page, once per app version.
    static var current: WhatsNewRelease {
        WhatsNewRelease(
            version: AppVersion.current,
            features: [
                WhatsNewFeature(
                    illustration: "WhatsNewPerformance",
                    titleKey: "whats_new_performance_title",
                    bodyKey: "whats_new_performance_body"
                )
            ]
        )
    }

    /// True until the reader has seen this release's screen.
    var isUnseen: Bool {
        Storage.load(key: .whatsNewLastSeenVersion) as? String != version
    }

    func markSeen() {
        Storage.save(.whatsNewLastSeenVersion, version)
    }
}

extension WhatsNewRelease {
    /// The release described by the `iosWhatsNewPagesConfig` feature flag:
    ///
    ///     { "version": "2.1",
    ///       "pages": [ { "image": "WhatsNewQada",
    ///                    "imageUrl": "https://…/whatsnew_qada_light.png",
    ///                    "imageUrlDark": "https://…/whatsnew_qada_dark.png",
    ///                    "title": "…", "description": "…", "position": 1 } ] }
    ///
    /// Nil, so the fallback page is used, when the flag is missing, isn't
    /// an object, has no `version`, or lists pages none of which can show.
    /// `"pages": []` is kept as an empty release: no What's New. Pages are sorted by `position`
    /// (pages without one go last, in file order). A page is skipped when
    /// it is missing its title or description, or has no image it can
    /// show: neither an `image` in this build's asset catalog nor an
    /// https `imageUrl`.
    ///
    /// `imageUrl` and `imageUrlDark` are optional and newer than `image`.
    /// Builds before them read only `image`, so keep `image` on pages
    /// whose illustration is in the catalog; a page with only `imageUrl`
    /// is skipped by those builds.
    init?(
        config: JSONValue?,
        hasImage: (String) -> Bool = { UIImage(named: $0) != nil }
    ) {
        guard case .object(let object)? = config,
              case .string(let version)? = object["version"],
              !version.isEmpty,
              case .array(let items)? = object["pages"] else {
            return nil
        }

        let pages = items.enumerated().compactMap { offset, item -> (Int, Int, WhatsNewFeature)? in
            guard case .object(let page) = item,
                  case .string(let title)? = page["title"], !title.isEmpty,
                  case .string(let description)? = page["description"] else {
                return nil
            }

            var image = ""
            if case .string(let name)? = page["image"], hasImage(name) {
                image = name
            }
            let imageURL = Self.hostedImageURL(page["imageUrl"])
            guard !image.isEmpty || imageURL != nil else { return nil }

            var position = Int.max
            if case .number(let raw)? = page["position"], let value = Int(exactly: raw) {
                position = value
            }
            let feature = WhatsNewFeature(
                illustration: image,
                titleKey: title,
                bodyKey: description,
                imageURL: imageURL,
                darkImageURL: imageURL == nil ? nil : Self.hostedImageURL(page["imageUrlDark"])
            )
            return (position, offset, feature)
        }

        guard !pages.isEmpty || items.isEmpty else { return nil }

        self.init(
            version: version,
            features: pages.sorted { ($0.0, $0.1) < ($1.0, $1.1) }.map(\.2)
        )
    }

    /// An https URL from the config, or nil.
    private static func hostedImageURL(_ value: JSONValue?) -> URL? {
        guard case .string(let raw)? = value,
              let url = URL(string: raw.trimmingCharacters(in: .whitespaces)),
              url.scheme?.lowercased() == "https",
              url.host?.isEmpty == false else {
            return nil
        }
        return url
    }
}
