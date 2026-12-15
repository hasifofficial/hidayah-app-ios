//
//  Constants.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation

struct Constants {
    static let feedbackEmail = "mohammadhasifafiq@gmail.com"
    static let websiteBaseUrl = "https://hidayah.hasifofficial.com"

    /// The website pages open in the app's language: Malay, Chinese, Tamil
    /// and Indonesian live under /ms/, /zh/, /ta/ and /id/, English at the
    /// root. Chinese is `zh-Hans` in the app but `zh` on the website, which
    /// is what the language code gives.
    static var websiteUrl: String { websiteUrl(path: "") }
    static var privacyUrl: String { websiteUrl(path: "privacy_policy.html") }
    static var termConditionUrl: String { websiteUrl(path: "term_condition.html") }

    /// Languages the website has its own pages for, besides English.
    static let websiteLanguages: Set<String> = ["ms", "zh", "ta", "id"]

    static func websiteUrl(
        path: String,
        language: Locale = .appLanguage
    ) -> String {
        let code = language.language.languageCode?.identifier ?? "en"
        let folder = websiteLanguages.contains(code) ? "\(code)/" : ""
        return "\(websiteBaseUrl)/\(folder)\(path)"
    }
    
    static func getLanguageFromCode(code: String) -> String {
        guard !code.isEmpty else {
            return NSLocalizedString(
                "quran_language_unknown",
                comment: ""
            )
        }

        if let name = Locale.current.localizedString(
            forLanguageCode: code.lowercased()
        ) {
            return name
        }

        return NSLocalizedString(
            "quran_language_unknown",
            comment: ""
        )
    }
}
