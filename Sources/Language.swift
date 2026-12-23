import Foundation

enum Language: String, CaseIterable {
    case system, english = "en", chinese = "zh-Hans"

    // Resolve in a specific sub-bundle so changing languages needs no relaunch.
    private static let englishBundle = resources(for: .english)
    private static let chineseBundle = resources(for: .chinese)

    private static func resources(for language: Language) -> Bundle {
        guard let url = Bundle.main.url(forResource: language.rawValue, withExtension: "lproj"),
              let bundle = Bundle(url: url) else { return .main }
        return bundle
    }

    var bundle: Bundle {
        switch self {
        case .system: .main
        case .english: Self.englishBundle
        case .chinese: Self.chineseBundle
        }
    }

    func text(_ key: String) -> String {
        bundle.localizedString(forKey: key, value: key, table: nil)
    }
}
