//
//  HisnLibraryTests.swift
//  hidayah-app-tests
//

import XCTest
@testable import hidayah_app

final class HisnLibraryTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("HisnLibraryTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
        try super.tearDownWithError()
    }

    private func write(_ json: String) throws {
        try Data(json.utf8).write(to: directory.appendingPathComponent(BundleHisnLoader.fileName))
    }

    // MARK: Language

    func test_appLanguage_should_matchAppLocalization() {
        // Arrange
        let localizations = [["ms"], ["id"], ["en"], ["ms-MY"]]

        // Act
        let languages = localizations.map { HisnLanguage.app(preferredLocalizations: $0) }

        // Assert
        XCTAssertEqual(languages, [.malay, .indonesian, .english, .malay])
    }

    func test_appLanguage_should_fallBackToEnglish_when_languageIsUnsupported() {
        // Arrange
        let localizations: [[String]] = [["ar"], []]

        // Act
        let languages = localizations.map { HisnLanguage.app(preferredLocalizations: $0) }

        // Assert
        XCTAssertEqual(languages, [.english, .english])
    }

    func test_savedLanguage_should_fallBack_until_oneIsSaved() {
        // Arrange
        let store = UserDefaults(suiteName: "HisnLibraryTests-\(UUID().uuidString)")
        let before = HisnLanguage.saved(in: store, fallback: .indonesian)

        // Act
        HisnLanguage.malay.save(to: store)

        // Assert
        XCTAssertEqual(before, .indonesian)
        XCTAssertEqual(HisnLanguage.saved(in: store, fallback: .indonesian), .malay)
    }

    func test_nativeName_should_nameEachLanguageInItself() {
        // Arrange
        let languages = HisnLanguage.allCases

        // Act
        let names = languages.map(\.nativeName)

        // Assert
        XCTAssertEqual(names, ["English", "Bahasa Melayu", "Bahasa Indonesia"])
    }

    // MARK: Failures

    func test_chapters_should_throwMissingResource_when_bundleIsMissing() {
        // Arrange
        let loader = BundleHisnLoader(directory: nil)

        // Act & Assert
        XCTAssertThrowsError(try loader.chapters(in: .english)) { error in
            XCTAssertEqual(error as? HisnLoadError, .missingResource)
        }
    }

    func test_chapters_should_throwMissingResource_when_fileIsMissing() {
        // Arrange
        let loader = BundleHisnLoader(directory: directory)

        // Act & Assert
        XCTAssertThrowsError(try loader.chapters(in: .english)) { error in
            XCTAssertEqual(error as? HisnLoadError, .missingResource)
        }
    }

    func test_chapters_should_throwCorrupt_when_jsonIsInvalid() throws {
        // Arrange
        try write("{ not json")
        let loader = BundleHisnLoader(directory: directory)

        // Act & Assert
        XCTAssertThrowsError(try loader.chapters(in: .english)) { error in
            XCTAssertEqual(error as? HisnLoadError, .corrupt)
        }
    }

    // MARK: Decoding

    func test_chapters_should_pickTextInRequestedLanguage_inBookOrder() throws {
        // Arrange
        try write(#"""
        {"chapters":[
          {"id":2,"title":{"ar":"ب","en":"Two","ms":"Dua","id":"Dua"},"duas":[]},
          {"id":1,"title":{"ar":"أ","en":"One","ms":"Satu","id":"Satu"},"duas":[
            {"id":5,"arabic":"ا","translation":{"en":"e5","ms":"m5","id":"i5"},"reference":{"en":"r","ms":"rm","id":"ri"}},
            {"id":4,"arabic":"ب","translation":{"en":"e4","ms":"m4","id":"i4"},"reference":{"en":"","ms":"","id":""}}
          ]}
        ]}
        """#)
        let loader = BundleHisnLoader(directory: directory)

        // Act
        let chapters = try loader.chapters(in: .malay)

        // Assert
        XCTAssertEqual(chapters.map(\.id), [1, 2])
        XCTAssertEqual(chapters.map(\.title), ["Satu", "Dua"])
        XCTAssertEqual(chapters.first?.arabicTitle, "أ")
        XCTAssertEqual(chapters.first?.duas.map(\.id), [4, 5])
        XCTAssertEqual(chapters.first?.duas.map(\.translation), ["m4", "m5"])
        XCTAssertEqual(chapters.first?.duas.map(\.reference), ["", "rm"])
    }

    func test_chapters_should_fallBackToEnglish_when_translationIsBlank() throws {
        // Arrange
        try write(#"""
        {"chapters":[{"id":1,"title":{"en":"One","id":" "},"duas":[
          {"id":1,"arabic":"ا","translation":{"en":"English"},"reference":{"en":"Muslim"}}
        ]}]}
        """#)
        let loader = BundleHisnLoader(directory: directory)

        // Act
        let chapter = try XCTUnwrap(loader.chapters(in: .indonesian).first)

        // Assert
        XCTAssertEqual(chapter.title, "One")
        XCTAssertEqual(chapter.arabicTitle, "")
        XCTAssertEqual(chapter.duas.first?.translation, "English")
        XCTAssertEqual(chapter.duas.first?.reference, "Muslim")
    }

    // MARK: Bundled content
    //
    // These guard against accidental edits to the religious text. They do
    // not prove it is correct; that needs a review against a printed
    // Hisnul Muslim.

    func test_bundledHisn_should_haveEveryChapterAndDua() throws {
        // Arrange
        let loader = BundleHisnLoader()

        // Act
        let chapters = try loader.chapters(in: .english)
        let duas = chapters.flatMap(\.duas)

        // Assert
        XCTAssertEqual(chapters.count, 132)
        XCTAssertEqual(chapters.map(\.id), Array(1...132))
        XCTAssertEqual(duas.count, 267)
        XCTAssertEqual(Set(duas.map(\.id)).count, duas.count)
        XCTAssertTrue(chapters.allSatisfy { !$0.duas.isEmpty })
    }

    func test_bundledHisn_should_haveTextInEveryLanguage() throws {
        // Arrange
        let loader = BundleHisnLoader()

        for language in HisnLanguage.allCases {
            // Act
            let chapters = try loader.chapters(in: language)
            let duas = chapters.flatMap(\.duas)

            // Assert
            XCTAssertTrue(chapters.allSatisfy { !$0.title.isEmpty && !$0.arabicTitle.isEmpty }, "\(language)")
            XCTAssertTrue(duas.allSatisfy { !$0.arabic.isEmpty && !$0.translation.isEmpty }, "\(language)")
            XCTAssertFalse(duas.contains { $0.translation.contains("\\n") || $0.arabic.contains("\\n") }, "\(language)")
        }
    }

    func test_bundledHisn_should_startWithWakingUp() throws {
        // Arrange
        let loader = BundleHisnLoader()

        // Act
        let english = try XCTUnwrap(loader.chapters(in: .english).first)
        let malay = try XCTUnwrap(loader.chapters(in: .malay).first)

        // Assert
        XCTAssertEqual(english.title, "Upon waking up")
        XCTAssertEqual(malay.title, "Doa ketika bangun dari tidur")
        XCTAssertEqual(english.arabicTitle, "أذكار الاستيقاظ من النوم")
        XCTAssertEqual(english.duas.first?.arabic, "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ.")
        XCTAssertEqual(english.duas.first?.reference, "Al-Bukhari with Fath al-Bari 11/113, Muslim 4/2083.")
    }

    func test_bundledHisn_should_titleChapter12AsGoingToTheMasjidInArabic() throws {
        // Arrange
        let loader = BundleHisnLoader()

        // Act
        let chapter = try XCTUnwrap(loader.chapters(in: .english).first { $0.id == 12 })

        // Assert
        XCTAssertEqual(chapter.title, "Supplication when going to the masjid")
        XCTAssertEqual(chapter.arabicTitle, "دعاء الذهاب إلى المسجد")
    }

    func test_bundledHisn_should_writeOutAalImraan190To200_when_dua4() throws {
        // Arrange
        let loader = BundleHisnLoader()

        // Act
        let dua = try XCTUnwrap(try loader.chapters(in: .malay).flatMap(\.duas).first { $0.id == 4 })

        // Assert
        XCTAssertTrue(dua.arabic.hasPrefix("﴿إِنَّ فِى خَلْقِ ٱلسَّمَٰوَٰتِ"))
        XCTAssertTrue(dua.arabic.hasSuffix("تُفْلِحُونَ٢٠٠﴾"))
        XCTAssertFalse(dua.arabic.contains("۝"))
        XCTAssertTrue(dua.translation.hasPrefix("Sesungguhnya pada kejadian langit dan bumi"))
    }

    func test_bundledHisn_should_usePlainDigits_when_numberIsNotAQuranVerse() throws {
        // Arrange
        let loader = BundleHisnLoader()
        let arabicDigits = CharacterSet(charactersIn: "٠١٢٣٤٥٦٧٨٩")

        // Act
        let outsideQuran = try loader.chapters(in: .english).flatMap(\.duas).map { dua in
            dua.arabic.replacingOccurrences(of: "﴿[^﴾]*﴾", with: "", options: .regularExpression)
        }

        // Assert
        XCTAssertFalse(outsideQuran.contains { $0.rangeOfCharacter(from: arabicDigits) != nil })
    }

    func test_bundledHisn_should_usePlainDigits_when_translationOrReference() throws {
        // Arrange
        let loader = BundleHisnLoader()
        let arabicDigits = CharacterSet(charactersIn: "٠١٢٣٤٥٦٧٨٩")

        for language in HisnLanguage.allCases {
            // Act
            let duas = try loader.chapters(in: language).flatMap(\.duas)

            // Assert
            XCTAssertFalse(duas.contains { $0.translation.rangeOfCharacter(from: arabicDigits) != nil }, "\(language)")
            XCTAssertFalse(duas.contains { $0.reference.rangeOfCharacter(from: arabicDigits) != nil }, "\(language)")
        }
    }
}
