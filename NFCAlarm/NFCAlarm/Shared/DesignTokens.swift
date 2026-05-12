import SwiftUI

/// Color and type tokens ported from the design's styles.css.
/// One source of truth — override here to reskin every screen.
enum DesignColor {
    static let bg       = Color(hex: 0xE7E5E0)
    static let bg2      = Color(hex: 0xECEAE5)
    static let card     = Color(hex: 0xF4F2EE)
    static let card2    = Color(hex: 0xEDEBE6)
    static let ink      = Color(hex: 0x0B0B0C)
    static let ink2     = Color(hex: 0x1A1A1C)
    static let muted    = Color(hex: 0x8A8780)
    static let muted2   = Color(hex: 0xB5B2AA)
    static let line     = Color(hex: 0x0B0B0C).opacity(0.08)
    static let line2    = Color(hex: 0x0B0B0C).opacity(0.04)
    static let active   = Color(hex: 0x0E0E10)
    static let onActive = Color(hex: 0xF4F2EE)
    static let accent   = Color(hex: 0xE94B3C)
    static let warn     = Color(hex: 0xC8A23A)
    static let sun      = Color(hex: 0xE8B548)
    static let alarmBg  = Color(hex: 0x0B0B0C)
    static let alarmRedBg = Color(hex: 0x3A0E0A)
}

enum DesignFont {
    /// Big numerals: time-of-day, countdowns, hero numbers.
    /// The design specifies Inter Tight 800 with -4% tracking; system Helvetica
    /// is the closest 100%-available substitute on iOS.
    static func display(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    /// Body / title text.
    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
    /// Eyebrow / small caps labels.
    static func eyebrow() -> Font {
        .system(size: 12, weight: .semibold).width(.standard)
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

// MARK: - Common view modifiers

struct CardStyle: ViewModifier {
    var radius: CGFloat = 18
    var dark: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(dark ? DesignColor.active : DesignColor.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .stroke(DesignColor.ink.opacity(0.04), lineWidth: 1)
                    )
            )
    }
}

extension View {
    func cardStyle(radius: CGFloat = 18, dark: Bool = false) -> some View {
        modifier(CardStyle(radius: radius, dark: dark))
    }
}

struct EyebrowText: View {
    let text: String
    var color: Color = DesignColor.muted
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .tracking(1.2)
            .foregroundStyle(color)
            .textCase(.uppercase)
    }
}
