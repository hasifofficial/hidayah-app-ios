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
enum TajweedLegendItem: CaseIterable, Sendable {
    case ghunnah
    case ikhfa
    case ikhfaShafawi
    case idghamWithGhunnah
    case idghamWithoutGhunnah
    case idghamShafawi
    case iqlab
    case qalqalah
    case maddNatural
    case maddPermissible
    case maddObligatory
    case maddNecessary
    case notPronounced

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
        case .notPronounced: return "tajweed_rule_not_pronounced"
        }
    }

    /// One line on how the rule is read, for the Tajweed Guide.
    var descriptionKey: String {
        titleKey + "_description"
    }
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
