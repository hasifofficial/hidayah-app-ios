//
//  DeeplinkManager.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation

@MainActor
class DeeplinkManager: NSObject {
    private let router: AppRouter

    init(router: AppRouter) {
        self.router = router

        super.init()
    }

    enum DeepLink {
        case quran
        case quranDetail(surahNumber: Int, selectedAyahNumber: Int?)
        case bookmark
        case tracker
        case mathurat(edition: MathuratEdition?, order: Int?)
        case hisn(chapter: Int?)
        case qibla
        case qada
        case prayer

        /// The main feature the link opens.
        var feature: AppFeature {
            switch self {
            case .quran, .quranDetail, .bookmark:
                return .quran
            case .tracker:
                return .tracker
            case .mathurat:
                return .mathurat
            case .hisn:
                return .hisn
            case .qibla:
                return .qibla
            case .qada:
                return .qada
            case .prayer:
                return .prayer
            }
        }

        static func build(from url: URL) -> DeepLink? {
            guard let components = URLComponents(url: url, resolvingAgainstBaseURL: true),
                  let host = components.host else { return nil }
            
            let pathComponents = components.path.components(separatedBy: "/").filter { !$0.isEmpty }
            
            switch host {
            case "inAppDeeplink":
                return handleTabDeeplink(pathComponents: pathComponents)
            default:
                return nil
            }
        }
        
        private static func handleTabDeeplink(pathComponents: [String]) -> DeepLink? {
            guard let firstComponent = pathComponents.first else { return nil }

            switch firstComponent {
            case "quran":
                var selectedAyahNumber: Int?

                if pathComponents.count > 1,
                   let surahNumber = Int(pathComponents[1]) {
                    if let ayahNumber = pathComponents[safe: 2] {
                        selectedAyahNumber = Int(ayahNumber)
                    }

                    return .quranDetail(
                        surahNumber: surahNumber,
                        selectedAyahNumber: selectedAyahNumber
                    )
                }
                return .quran
            case "bookmark":
                return .bookmark
            case "tracker":
                return .tracker
            case "mathurat":
                // `mathurat/<order>` is a Sughra entry, as links were before
                // Kubra; `mathurat/kubra/<order>` names the edition.
                let edition = pathComponents[safe: 1].flatMap(MathuratEdition.init(rawValue:))
                let orderIndex = edition == nil ? 1 : 2
                return .mathurat(
                    edition: edition ?? (pathComponents.count > 1 ? .sughra : nil),
                    order: pathComponents[safe: orderIndex].flatMap { Int($0) }
                )
            case "hisn":
                return .hisn(chapter: pathComponents[safe: 1].flatMap { Int($0) })
            case "qibla":
                return .qibla
            case "qada":
                return .qada
            case "prayer":
                return .prayer
            default:
                return nil
            }
        }
    }

    @discardableResult
    func handleDeepLink(
        url: URL
    ) -> Bool {
        #if DEBUG
        print("🔗 Deeplink received: \(url.absoluteString)")
        #endif

        guard let deepLink = DeepLink.build(from: url) else {
            #if DEBUG
            print("⚠️ Deeplink could not be parsed")
            #endif
            return false
        }

        // A feature turned off by its flag can't be opened from a link
        // either, such as an old notification.
        guard router.availability.isEnabled(deepLink.feature) else {
            #if DEBUG
            print("⚠️ Deeplink ignored: \(deepLink.feature) is turned off")
            #endif
            return false
        }

        router.settingsPresented = false

        switch deepLink {
        case .quran:
            router.openReading([.quranList])
        case .bookmark:
            router.openReading([.quranList, .bookmarkList])
        case .tracker:
            router.selectTab(.tracker)
        case .mathurat(let edition, let order):
            router.openMathurat(edition: edition, focusOrder: order)
        case .hisn(let chapter):
            router.openHisnulMuslim(chapter: chapter)
        case .qibla:
            router.openHome([.explore, .qibla])
        case .qada:
            router.openHome([.explore, .qadaFasting])
        case .prayer:
            router.openHome([.prayerTimes])
        case .quranDetail(let surahNumber, let selectedAyahNumber):
            router.openReading([
                .quranList,
                .surahDetail(
                    surahNumber: surahNumber,
                    title: nil,
                    bookmarkedAyah: selectedAyahNumber
                )
            ])
        }

        #if DEBUG
        print("✅ Deeplink handled")
        #endif

        return true
    }
}
