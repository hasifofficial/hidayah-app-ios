//
//  Tajweed.swift
//  hidayah-app
//

import Foundation

/// A tajweed rule, keyed by the letter the `quran-tajweed` edition marks it
/// with.
enum TajweedRule: String, CaseIterable, Sendable {
    case hamzatWasl = "h"
    case silent = "s"
    case lamShamsiyyah = "l"
    case maddNatural = "n"
    case maddPermissible = "p"
    case maddObligatory = "o"
    case maddNecessary = "m"
    case qalqalah = "q"
    case ikhfaShafawi = "c"
    case ikhfa = "f"
    case idghamShafawi = "w"
    case iqlab = "i"
    case idghamWithGhunnah = "a"
    case idghamWithoutGhunnah = "u"
    case idghamMutajanisayn = "d"
    case idghamMutaqaribayn = "b"
    case ghunnah = "g"
}

/// One row of the tajweed colour key. Rules whose letters aren't
/// pronounced share one grey row.
///
/// Listed in the order of the Mushaf's colour key: the madd reds and
/// golds, the ghunnah greens, the blues, then grey.
enum TajweedLegendItem: CaseIterable, Sendable {
    case maddNecessary
    case maddObligatory
    case maddPermissible
    case maddNatural
    case ghunnah
    case ikhfa
    case ikhfaShafawi
    case idghamWithGhunnah
    case idghamWithoutGhunnah
    case idghamShafawi
    case iqlab
    case qalqalah
    /// Heavy letters. The Mushaf colours them; the List mode text doesn't
    /// mark them.
    case heavyLetters
    case notPronounced

    /// The rows for a key or guide; heavy letters only where they are
    /// coloured.
    static func items(includingHeavyLetters: Bool) -> [TajweedLegendItem] {
        allCases.filter { includingHeavyLetters || $0 != .heavyLetters }
    }

    /// The Mushaf colour the rule shares with other rows.
    var swatch: TajweedSwatch {
        switch self {
        case .maddNecessary: return .maddNecessary
        case .maddObligatory: return .maddObligatory
        case .maddPermissible: return .maddPermissible
        case .maddNatural: return .maddNatural
        case .ghunnah, .ikhfa, .ikhfaShafawi, .idghamWithGhunnah,
             .idghamShafawi, .iqlab:
            return .ghunnah
        case .qalqalah: return .qalqalah
        case .heavyLetters: return .heavyLetters
        // The merged noon isn't heard, so it is grey as in the Mushaf.
        case .idghamWithoutGhunnah, .notPronounced: return .notPronounced
        }
    }

    var titleKey: String {
        switch self {
        case .ghunnah: return "tajweed_rule_ghunnah"
        case .ikhfa: return "tajweed_rule_ikhfa"
        case .ikhfaShafawi: return "tajweed_rule_ikhfa_shafawi"
        case .idghamWithGhunnah: return "tajweed_rule_idgham_ghunnah"
        case .idghamWithoutGhunnah: return "tajweed_rule_idgham_no_ghunnah"
        case .idghamShafawi: return "tajweed_rule_idgham_shafawi"
        case .iqlab: return "tajweed_rule_iqlab"
        case .qalqalah: return "tajweed_rule_qalqalah"
        case .maddNatural: return "tajweed_rule_madd_natural"
        case .maddPermissible: return "tajweed_rule_madd_permissible"
        case .maddObligatory: return "tajweed_rule_madd_obligatory"
        case .maddNecessary: return "tajweed_rule_madd_necessary"
        case .heavyLetters: return "tajweed_rule_heavy_letters"
        case .notPronounced: return "tajweed_rule_not_pronounced"
        }
    }

    /// One line on how the rule is read, for the Tajweed Guide.
    var descriptionKey: String {
        titleKey + "_description"
    }
}

/// The colours of the Mushaf's tajweed key, one per group of rules, in
/// the order the key lists them.
enum TajweedSwatch: CaseIterable, Sendable {
    case maddNecessary
    case maddObligatory
    case maddPermissible
    case maddNatural
    case ghunnah
    case qalqalah
    case heavyLetters
    case notPronounced
}

extension TajweedRule {
    var legendItem: TajweedLegendItem {
        switch self {
        case .ghunnah: return .ghunnah
        case .ikhfa: return .ikhfa
        case .ikhfaShafawi: return .ikhfaShafawi
        case .idghamWithGhunnah: return .idghamWithGhunnah
        case .idghamWithoutGhunnah: return .idghamWithoutGhunnah
        case .idghamShafawi: return .idghamShafawi
        case .iqlab: return .iqlab
        case .qalqalah: return .qalqalah
        case .maddNatural: return .maddNatural
        case .maddPermissible: return .maddPermissible
        case .maddObligatory: return .maddObligatory
        case .maddNecessary: return .maddNecessary
        case .hamzatWasl, .silent, .lamShamsiyyah,
             .idghamMutajanisayn, .idghamMutaqaribayn:
            return .notPronounced
        }
    }
}

/// An ayah from the `quran-tajweed` edition, split into runs of text that
/// share one rule.
///
/// The edition marks a rule as `[code[letters]`, where the code is a rule
/// letter with an optional `:id`, as in `[h:4[ٱ]`. Marks can nest, as in
/// `[o[ُوٓ[s[اْ]]`, and the innermost rule colours the letters. A bracket
/// with no code, which a few ayahs have, only groups letters.
struct TajweedText: Equatable, Sendable {
    struct Run: Equatable, Sendable {
        var text: String
        let rule: TajweedRule?
    }

    static let editionIdentifier = "quran-tajweed"

    let runs: [Run]

    init(runs: [Run]) {
        self.runs = runs
    }

    init(markup: String) {
        // Scalars, not Characters: a harakah right after `[` would join the
        // bracket into one Character.
        let scalars = Array(markup.unicodeScalars)
        // nil entries are brackets without a rule; they only group letters.
        var open: [TajweedRule?] = []
        var runs: [Run] = []
        var index = 0

        func append(_ scalar: Unicode.Scalar) {
            let rule = open.last { $0 != nil } ?? nil
            if let last = runs.last, last.rule == rule {
                runs[runs.count - 1].text.unicodeScalars.append(scalar)
            } else {
                runs.append(Run(text: String(scalar), rule: rule))
            }
        }

        while index < scalars.count {
            let scalar = scalars[index]

            if scalar == "[" {
                if let (code, next) = Self.ruleHead(in: scalars, from: index + 1) {
                    open.append(TajweedRule(rawValue: code))
                    index = next
                } else {
                    open.append(nil)
                    index += 1
                }
            } else if scalar == "]", !open.isEmpty {
                open.removeLast()
                index += 1
            } else {
                append(scalar)
                index += 1
            }
        }

        self.runs = runs
    }

    /// The ayah without its marks.
    var plainText: String {
        runs.map(\.text).joined()
    }

    /// A stretch of text in one colour; nil is the text's own colour.
    struct ColorRun: Equatable, Sendable {
        let text: String
        let swatch: TajweedSwatch?
    }

    /// The ayah as the Mushaf colours it.
    ///
    /// The edition marks the noon and meem rules across two letters: the
    /// noon, meem or tanween and the letter after it. The Mushaf colours
    /// them apart, so this does too: the hidden noon or meem of ikhfa is
    /// green; a noon or tanween merged by idgham or turned by iqlab is
    /// grey, and iqlab's small meem green; the letter merged into is green
    /// when the merge is nasal, and otherwise keeps the text's colour.
    var colorRuns: [ColorRun] {
        var result: [ColorRun] = []

        func append(_ scalar: Unicode.Scalar, _ swatch: TajweedSwatch?) {
            if let last = result.last, last.swatch == swatch {
                result[result.count - 1] = ColorRun(
                    text: last.text + String(scalar),
                    swatch: swatch
                )
            } else {
                result.append(ColorRun(text: String(scalar), swatch: swatch))
            }
        }

        for run in runs {
            let scalars = Array(run.text.unicodeScalars)
            guard let rule = run.rule,
                  let pair = Self.pairColors(of: rule),
                  let target = scalars.lastIndex(where: Self.isLetter),
                  target > 0 else {
                let swatch = run.rule?.legendItem.swatch
                scalars.forEach { append($0, swatch) }
                continue
            }

            for (index, scalar) in scalars.enumerated() {
                if index >= target {
                    append(scalar, pair.target)
                } else if scalar == Self.smallMeem {
                    append(scalar, .ghunnah)
                } else if pair.carriers.contains(scalar) {
                    append(scalar, pair.carrier)
                } else {
                    append(scalar, nil)
                }
            }
        }
        return result
    }

    private static let noon: Unicode.Scalar = "\u{0646}"
    private static let meem: Unicode.Scalar = "\u{0645}"
    private static let smallMeem: Unicode.Scalar = "\u{06E2}"
    /// Fathatan, dammatan, kasratan and their open forms.
    private static let tanween: Set<Unicode.Scalar> = [
        "\u{064B}", "\u{064C}", "\u{064D}", "\u{08F0}", "\u{08F1}", "\u{08F2}"
    ]

    /// For a rule marked across two letters: which letters carry it, their
    /// colour, and the colour of the letter after them.
    private static func pairColors(of rule: TajweedRule) -> (
        carriers: Set<Unicode.Scalar>,
        carrier: TajweedSwatch?,
        target: TajweedSwatch?
    )? {
        let noonOrTanween = tanween.union([noon])
        switch rule {
        case .ikhfa: return (noonOrTanween, .ghunnah, nil)
        case .ikhfaShafawi: return ([meem], .ghunnah, nil)
        case .idghamWithGhunnah: return (noonOrTanween, .notPronounced, .ghunnah)
        case .idghamShafawi: return ([], nil, .ghunnah)
        case .idghamWithoutGhunnah: return (noonOrTanween, .notPronounced, nil)
        case .iqlab: return (noonOrTanween, .notPronounced, nil)
        default: return nil
        }
    }

    private static func isLetter(_ scalar: Unicode.Scalar) -> Bool {
        scalar.properties.generalCategory == .otherLetter
    }

    private static func string(_ scalars: ArraySlice<Unicode.Scalar>) -> String {
        var string = String.UnicodeScalarView()
        string.append(contentsOf: scalars)
        return String(string)
    }

    /// Reads `x[` or `x:123[` from `start`, returning the rule letter and
    /// the index after the second bracket.
    private static func ruleHead(
        in scalars: [Unicode.Scalar],
        from start: Int
    ) -> (code: String, next: Int)? {
        guard start < scalars.count,
              ("a"..."z").contains(scalars[start]) else {
            return nil
        }

        var index = start + 1
        if index < scalars.count, scalars[index] == ":" {
            index += 1
            while index < scalars.count,
                  ("0"..."9").contains(scalars[index]) {
                index += 1
            }
        }

        guard index < scalars.count, scalars[index] == "[" else {
            return nil
        }
        return (String(scalars[start]), index + 1)
    }
}
