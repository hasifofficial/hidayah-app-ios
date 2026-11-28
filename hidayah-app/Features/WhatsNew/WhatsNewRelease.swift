//
//  WhatsNewRelease.swift
//  hidayah-app
//
//  The features a release introduces, and whether the reader has seen them.
//

import Foundation
import UIKit

struct WhatsNewFeature: Identifiable, Equatable {
    /// Name of the illustration in the asset catalog.
    let illustration: String
    /// A localization key, or the text itself for pages from the config.
    let titleKey: String
    /// A localization key, or the text itself for pages from the config.
    let bodyKey: String

    var id: String { illustration + "|" + titleKey }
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
    ///       "pages": [ { "image": "WhatsNewQada", "title": "…",
    ///                    "description": "…", "position": 1 } ] }
    ///
    /// Nil, so the fallback page is used, when the flag is missing, isn't
    /// an object, has no `version`, or lists pages none of which can show.
    /// `"pages": []` is kept as an empty release: no What's New. Pages are sorted by `position`
    /// (pages without one go last, in file order). A page is skipped when
    /// it is missing its image, title or description, or when its image
    /// isn't in this build's asset catalog (one added in a later version).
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
                  case .string(let image)? = page["image"], hasImage(image),
                  case .string(let title)? = page["title"], !title.isEmpty,
                  case .string(let description)? = page["description"] else {
                return nil
            }

            var position = Int.max
            if case .number(let raw)? = page["position"], let value = Int(exactly: raw) {
                position = value
            }
            return (position, offset, WhatsNewFeature(illustration: image, titleKey: title, bodyKey: description))
        }

        guard !pages.isEmpty || items.isEmpty else { return nil }

        self.init(
            version: version,
            features: pages.sorted { ($0.0, $0.1) < ($1.0, $1.1) }.map(\.2)
        )
    }
}
