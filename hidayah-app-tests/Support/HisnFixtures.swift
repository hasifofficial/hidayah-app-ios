//
//  HisnFixtures.swift
//  hidayah-app-tests
//

import Foundation
@testable import hidayah_app

final class FakeHisnLoader: HisnLoading, @unchecked Sendable {
    var chapters: [HisnChapter]
    var error: Error?
    private(set) var requests: [HisnLanguage] = []

    init(chapters: [HisnChapter] = HisnFixtures.chapters()) {
        self.chapters = chapters
    }

    func chapters(in language: HisnLanguage) throws -> [HisnChapter] {
        requests.append(language)
        if let error {
            throw error
        }
        return chapters
    }
}

enum HisnFixtures {
    static func dua(
        id: Int,
        translation: String = "Praise is to Allah",
        reference: String = "Al-Bukhari [6312]"
    ) -> HisnDua {
        HisnDua(
            id: id,
            arabic: "الْحَمْدُ لِلَّهِ \(id)",
            translation: translation,
            reference: reference
        )
    }

    /// Three chapters: waking up, wearing clothes and entering the mosque.
    static func chapters() -> [HisnChapter] {
        [
            HisnChapter(
                id: 1,
                title: "Upon waking up",
                arabicTitle: "أذكار الاستيقاظ من النوم",
                duas: [dua(id: 1), dua(id: 2, translation: "None has the right to be worshipped except Allah")]
            ),
            HisnChapter(
                id: 2,
                title: "Supplication when wearing clothes",
                arabicTitle: "دعاء لبس الثوب",
                duas: [dua(id: 3, translation: "Praise is to Allah Who clothed me", reference: "")]
            ),
            HisnChapter(
                id: 12,
                title: "Supplication when entering the mosque",
                arabicTitle: "دعاء دخول المسجد",
                duas: [dua(id: 20, translation: "I seek refuge in Allah the Supreme")]
            )
        ]
    }
}
