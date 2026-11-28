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
    /// The main feature the page shows. The page hides while that feature
    /// is turned off.
    var feature: AppFeature? = nil

    var id: String { illustration + "|" + titleKey }
}

struct WhatsNewRelease: Equatable {
    /// Compared with what the reader last saw, so each release shows once.
    let version: String
    let features: [WhatsNewFeature]

    static let current = WhatsNewRelease(
        version: "2.0",
        features: [
            WhatsNewFeature(
                illustration: "WhatsNewRefresh",
                titleKey: "whats_new_refresh_title",
                bodyKey: "whats_new_refresh_body"
            ),
            WhatsNewFeature(
                illustration: "WhatsNewMushaf",
                titleKey: "whats_new_mushaf_title",
                bodyKey: "whats_new_mushaf_body",
                feature: .quran
            ),
            WhatsNewFeature(
                illustration: "WhatsNewMathurat",
                titleKey: "whats_new_mathurat_title",
                bodyKey: "whats_new_mathurat_body",
                feature: .mathurat
            ),
            WhatsNewFeature(
                illustration: "WhatsNewTasbih",
                titleKey: "whats_new_tasbih_title",
                bodyKey: "whats_new_tasbih_body",
                feature: .tasbih
            ),
            WhatsNewFeature(
                illustration: "WhatsNewTracker",
                titleKey: "whats_new_tracker_title",
                bodyKey: "whats_new_tracker_body",
                feature: .tracker
            ),
            WhatsNewFeature(
                illustration: "WhatsNewWidgets",
                titleKey: "whats_new_widgets_title",
                bodyKey: "whats_new_widgets_body"
            ),
            WhatsNewFeature(
                illustration: "WhatsNewQibla",
                titleKey: "whats_new_qibla_title",
                bodyKey: "whats_new_qibla_body",
                feature: .qibla
            ),
            WhatsNewFeature(
                illustration: "WhatsNewRakaat",
                titleKey: "whats_new_rakaat_title",
                bodyKey: "whats_new_rakaat_body",
                feature: .rakaat
            ),
            WhatsNewFeature(
                illustration: "WhatsNewQada",
                titleKey: "whats_new_qada_title",
                bodyKey: "whats_new_qada_body",
                feature: .qada
            ),
            WhatsNewFeature(
                illustration: "WhatsNewWatch",
                titleKey: "whats_new_watch_title",
                bodyKey: "whats_new_watch_body"
            )
        ]
    )

    /// This release without the pages of features that are turned off.
    func filtered(by availability: FeatureAvailability) -> WhatsNewRelease {
        WhatsNewRelease(
            version: version,
            features: features.filter { page in page.feature.map(availability.isEnabled) ?? true }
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
    /// The release described by the `whatsNewPagesConfig` feature flag:
    ///
    ///     { "version": "2.1",
    ///       "pages": [ { "image": "WhatsNewQada", "title": "…",
    ///                    "description": "…", "position": 1,
    ///                    "os": ["ios"] } ] }
    ///
    /// Nil when the flag is missing, isn't an object, or has no `version`,
    /// so the bundled release is used. Pages are sorted by `position`
    /// (pages without one go last, in file order). `os` (an array, or one
    /// string) limits a page to those platforms; without it the page shows
    /// everywhere. A page is also skipped when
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
                  case .string(let description)? = page["description"],
                  Self.isForThisPlatform(page["os"]) else {
                return nil
            }

            var position = Int.max
            if case .number(let raw)? = page["position"], let value = Int(exactly: raw) {
                position = value
            }
            return (position, offset, WhatsNewFeature(illustration: image, titleKey: title, bodyKey: description))
        }

        self.init(
            version: version,
            features: pages.sorted { ($0.0, $0.1) < ($1.0, $1.1) }.map(\.2)
        )
    }

    /// Whether a page's `os` value includes iOS. Missing means every
    /// platform; a value that isn't a string or list of strings matches none.
    private static func isForThisPlatform(_ os: JSONValue?) -> Bool {
        switch os {
        case nil, .null?:
            return true
        case .string(let name)?:
            return name.lowercased() == "ios"
        case .array(let names)?:
            return names.contains { name in
                if case .string(let name) = name { return name.lowercased() == "ios" }
                return false
            }
        default:
            return false
        }
    }
}
