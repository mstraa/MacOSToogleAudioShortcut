import Foundation

/// Two languages only: French when the system's preferred language is French, English otherwise.
enum L10n {
    static let isFrench: Bool = (Locale.preferredLanguages.first ?? "en").lowercased().hasPrefix("fr")
}

/// Returns the English or French string depending on the system language.
func tr(_ en: String, _ fr: String) -> String { L10n.isFrench ? fr : en }
