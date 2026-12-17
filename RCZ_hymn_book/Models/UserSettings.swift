//
//  UserSettings.swift
//  RCZ_hymn_book
//
//  Created by Adrian Madhigi on 19/6/2025.
//

import SwiftUI
import Observation

// MARK: - Font Family

enum FontFamily: String, CaseIterable, Identifiable {
    case system = "System"
    case georgia = "Georgia"
    case times = "Times New Roman"
    case helvetica = "Helvetica"
    case palatino = "Palatino"
    case baskerville = "Baskerville"

    var id: String { rawValue }

    var displayName: String {
        self == .system ? "System Default" : rawValue
    }
}

// MARK: - Background Theme

enum BackgroundTheme: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
    case sepia = "Sepia"

    var id: String { rawValue }

    var displayName: String {
        self == .system ? "Auto" : rawValue
    }

    /// Forced appearance for the whole app; `nil` follows the device.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light, .sepia: .light
        case .dark: .dark
        }
    }

    var backgroundColor: Color { Color(uiColor) }
    var textColor: Color { Color(textUIColor) }
    // 0.72 keeps secondary text above 4.5:1 contrast on every page color, sepia included.
    var secondaryTextColor: Color { Color(textUIColor).opacity(0.72) }

    /// Verse-number color; system blue is too faint on sepia.
    var accentColor: Color? {
        self == .sepia ? Color(red: 0.55, green: 0.3, blue: 0.1) : nil
    }

    var uiColor: UIColor {
        switch self {
        case .system: .systemBackground
        case .light: .white
        case .dark: UIColor(red: 0.05, green: 0.05, blue: 0.05, alpha: 1)
        case .sepia: UIColor(red: 0.97, green: 0.94, blue: 0.85, alpha: 1)
        }
    }

    var textUIColor: UIColor {
        switch self {
        case .system: .label
        case .light: .black
        case .dark: UIColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1)
        case .sepia: UIColor(red: 0.2, green: 0.15, blue: 0.1, alpha: 1)
        }
    }
}

// MARK: - User Settings

/// Reading preferences, saved in UserDefaults.
@MainActor
@Observable
final class UserSettings {
    static let fontSizeRange: ClosedRange<Double> = 12...40
    static let lineSpacingRange: ClosedRange<Double> = 0...16

    var fontSize: Double { didSet { defaults.set(fontSize, forKey: "fontSize") } }
    var fontFamily: FontFamily { didSet { defaults.set(fontFamily.rawValue, forKey: "fontFamily") } }
    var lineSpacing: Double { didSet { defaults.set(lineSpacing, forKey: "lineSpacing") } }
    var backgroundTheme: BackgroundTheme { didSet { defaults.set(backgroundTheme.rawValue, forKey: "backgroundTheme") } }
    var showVerseNumbers: Bool { didSet { defaults.set(showVerseNumbers, forKey: "showVerseNumbers") } }
    var keepScreenOn: Bool { didSet { defaults.set(keepScreenOn, forKey: "keepScreenOn") } }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // double(forKey:)/bool(forKey:) also read launch arguments, which arrive as strings.
        fontSize = defaults.object(forKey: "fontSize") != nil ? defaults.double(forKey: "fontSize") : 18
        fontFamily = FontFamily(rawValue: defaults.string(forKey: "fontFamily") ?? "") ?? .system
        lineSpacing = defaults.object(forKey: "lineSpacing") != nil ? defaults.double(forKey: "lineSpacing") : 6
        backgroundTheme = BackgroundTheme(rawValue: defaults.string(forKey: "backgroundTheme") ?? "") ?? .system
        showVerseNumbers = defaults.object(forKey: "showVerseNumbers") != nil ? defaults.bool(forKey: "showVerseNumbers") : true
        keepScreenOn = defaults.object(forKey: "keepScreenOn") != nil ? defaults.bool(forKey: "keepScreenOn") : true
    }

    func resetToDefaults() {
        fontSize = 18
        fontFamily = .system
        lineSpacing = 6
        backgroundTheme = .system
        showVerseNumbers = true
        keepScreenOn = true
    }

    func adjustFontSize(by step: Double) {
        fontSize = min(max(fontSize + step, Self.fontSizeRange.lowerBound), Self.fontSizeRange.upperBound)
    }

    // MARK: Fonts
    // `scale` comes from @ScaledMetric in the view, so the reader also follows the system text size.

    func bodyFont(scale: CGFloat = 1) -> Font {
        font(size: fontSize * scale)
    }

    func titleFont(scale: CGFloat = 1) -> Font {
        font(size: (fontSize + 8) * scale).weight(.bold)
    }

    func font(size: CGFloat) -> Font {
        fontFamily == .system ? .system(size: size) : .custom(fontFamily.rawValue, fixedSize: size)
    }
}
