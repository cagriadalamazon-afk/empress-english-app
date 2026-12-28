import Foundation
import SwiftUI

/// In-app language switching, independent of the iPhone's system language.
/// The chosen language is used for the interface and for word meanings.
@MainActor
final class LanguageStore: ObservableObject {
    static let defaultsKey = "ee.language"

    @Published private(set) var language: NativeLanguage?
    private var bundle: Bundle = .main
    private let englishBundle: Bundle
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        englishBundle = Self.bundle(for: .en) ?? .main
        if let raw = defaults.string(forKey: Self.defaultsKey), let stored = NativeLanguage(rawValue: raw) {
            select(stored)
        }
    }

    /// Language to suggest first in the picker: the iPhone's own language when we support it.
    static var suggested: NativeLanguage {
        NativeLanguage.deviceGuess
    }

    var current: NativeLanguage { language ?? .en }

    func select(_ language: NativeLanguage) {
        self.language = language
        bundle = Self.bundle(for: language) ?? englishBundle
        defaults.set(language.rawValue, forKey: Self.defaultsKey)
    }

    /// Localized UI string. Falls back to English if a key is missing.
    func t(_ key: String) -> String {
        let missing = "\u{0}"
        let value = bundle.localizedString(forKey: key, value: missing, table: nil)
        if value != missing { return value }
        return englishBundle.localizedString(forKey: key, value: key, table: nil)
    }

    func t(_ key: String, _ args: CVarArg...) -> String {
        String(format: t(key), locale: current.locale, arguments: args)
    }

    func meaning(of word: Word) -> String { word.meaning(in: current) }

    /// "adjective · прилагательное": the English part of speech with its name in the learner's language.
    func posLabel(_ pos: String) -> String {
        let english = WordBank.posLabel(pos)
        let key = "pos.\(pos)"
        let local = t(key)
        guard current.hasMeanings, local != key, local.lowercased() != english else { return english }
        return "\(english) · \(local)"
    }

    private static func bundle(for language: NativeLanguage) -> Bundle? {
        guard let path = Bundle.main.path(forResource: language.rawValue, ofType: "lproj") else { return nil }
        return Bundle(path: path)
    }
}
