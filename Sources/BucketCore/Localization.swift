import Foundation

/// The language Bucket speaks. English and Spanish for now; anything else falls back to English.
public enum Language: String, CaseIterable {
    case en, es

    /// Read once at launch from the macOS language list (System Settings › General › Language & Region, including the
    /// per-app override there). `BUCKET_LANG=es|en` forces one, for renders and checks.
    public static var current: Language = detect()

    /// The first language in `preferred` that Bucket speaks wins: ["fr-FR", "es-AR", "en-US"] → Spanish.
    public static func detect(preferred: [String] = Locale.preferredLanguages,
                              environment: [String: String] = ProcessInfo.processInfo.environment) -> Language {
        if let forced = environment["BUCKET_LANG"].flatMap(Language.init(rawValue:)) { return forced }
        for id in preferred {
            let code = Locale(identifier: id).language.languageCode?.identifier ?? String(id.prefix(2))
            if let l = Language(rawValue: code.lowercased()) { return l }
        }
        return .en
    }
}

/// One user-facing string in both languages, side by side where it is used. Logs, the CLI and what is pasted for an
/// agent (the numbered prompt, the recording note) stay in English.
@inline(__always)
public func L(_ en: String, _ es: String) -> String { Language.current == .es ? es : en }
