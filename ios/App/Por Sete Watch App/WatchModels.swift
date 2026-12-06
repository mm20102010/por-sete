import Foundation

enum WatchLanguage: String, CaseIterable, Identifiable {
    case ptBR = "pt-BR"
    case en = "en"
    case es = "es"
    case ja = "ja-JP"
    case zhHans = "zh-CN"
    case zhHant = "zh-TW"
    case ko = "ko-KR"
    case de = "de-DE"
    case fr = "fr-FR"
    case it = "it-IT"
    case auto = "auto"

    var id: String { rawValue }

    static func match(_ value: String) -> WatchLanguage? {
        let parts = value.replacingOccurrences(of: "_", with: "-").lowercased().split(separator: "-")
        guard let code = parts.first else { return nil }
        if code == "zh" {
            if parts.contains("hant") { return .zhHant }
            if parts.contains("hans") { return .zhHans }
            return parts.contains("tw") || parts.contains("hk") || parts.contains("mo") ? .zhHant : .zhHans
        }
        switch code {
        case "pt": return .ptBR
        case "en": return .en
        case "es": return .es
        case "ja": return .ja
        case "ko": return .ko
        case "de": return .de
        case "fr": return .fr
        case "it": return .it
        default: return nil
        }
    }

    static func deviceLanguage(_ preferred: [String] = Locale.preferredLanguages) -> WatchLanguage {
        preferred.compactMap(match).first ?? .ptBR
    }

    static func ordered(_ preferred: [String] = Locale.preferredLanguages) -> [WatchLanguage] {
        let languages = allCases.filter { $0 != .auto }
        guard let first = preferred.first.flatMap(match) else { return [.auto] + languages }
        return [.auto, first] + languages.filter { $0 != first }
    }

    var resolved: WatchLanguage { self == .auto ? Self.deviceLanguage() : self }

    var decimalSeparator: String {
        switch resolved {
        case .en, .ja, .zhHans, .zhHant, .ko: return "."
        default: return ","
        }
    }

    var nativeName: String {
        switch self {
        case .ptBR: return "Português"
        case .en: return "English"
        case .es: return "Español"
        case .ja: return "日本語"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .ko: return "한국어"
        case .de: return "Deutsch"
        case .fr: return "Français"
        case .it: return "Italiano"
        case .auto: return "Automatic"
        }
    }
}

enum WatchAnswerMode: String, CaseIterable, Identifiable {
    case truncate
    case round
    var id: String { rawValue }
}

enum WatchDifficulty: String, CaseIterable, Identifiable {
    case beginner
    case intermediate
    case advanced
    var id: String { rawValue }
}
