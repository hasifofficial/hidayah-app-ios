//
//  SurahEndpoints.swift
//  hidayah-app
//
//  Created by Mohammad Hasif Afiq on 02/11/2026.
//

import Foundation

enum SurahEndpoints {
    case getSurahEdition
    case getSurahList
    /// With `includeTajweed`, the tajweed text comes between the recitation
    /// and the translation, so the translation stays last.
    case getSurahDetail(
        surahNo: Int,
        recitationId: String,
        translationId: String,
        includeTajweed: Bool = false
    )
    /// Only the recitation, for each ayah's audio.
    case getSurahRecitation(surahNo: Int, recitationId: String)
}

extension SurahEndpoints: Endpoint {
    var path: String {
        switch self {
        case .getSurahEdition:
            return "/v1/edition"
        case .getSurahList:
            return "/v1/surah"
        case .getSurahDetail(let surahNo, let recitationId, let translationId, let includeTajweed):
            let editions = includeTajweed
                ? [recitationId, TajweedText.editionIdentifier, translationId]
                : [recitationId, translationId]
            return "/v1/surah/\(surahNo)/editions/\(editions.joined(separator: ","))"
        case .getSurahRecitation(let surahNo, let recitationId):
            return "/v1/surah/\(surahNo)/editions/\(recitationId)"
        }
    }

    var method: RequestMethod {
        switch self {
        case .getSurahEdition, .getSurahList, .getSurahDetail, .getSurahRecitation:
            return .get
        }
    }
    
    var header: [String: String]? {
        switch self {
        case .getSurahEdition, .getSurahList, .getSurahDetail, .getSurahRecitation:
            return nil
        }
    }
    
    var body: [String: String]? {
        switch self {
        case .getSurahEdition, .getSurahList, .getSurahDetail, .getSurahRecitation:
            return nil
        }
    }
}
