import SwiftUI

// MARK: - Day pill row (S M T W T F S, filled when active)

struct DayPills: View {
    let active: Set<Weekday>
    var dark: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Weekday.allCases) { day in
                let on = active.contains(day)
                ZStack {
                    Circle()
                        .fill(on
                              ? (dark ? DesignColor.onActive : DesignColor.ink)
                              : Color.clear)
                    Text(day.shortLabel)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(
                            on
                                ? (dark ? DesignColor.ink : DesignColor.bg)
                                : (dark
                                   ? Color.white.opacity(0.35)
                                   : DesignColor.muted2)
                        )
                }
                .frame(width: 18, height: 18)
            }
        }
    }
}

// MARK: - iOS-style toggle

struct AppToggle: View {
    @Binding var isOn: Bool
    var tint: Color = DesignColor.active
    var dark: Bool = false

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                isOn.toggle()
            }
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? tint : (dark
                                         ? Color.white.opacity(0.2)
                                         : DesignColor.ink.opacity(0.12)))
                Circle()
                    .fill(.white)
                    .shadow(color: .black.opacity(0.18), radius: 1, y: 1)
                    .shadow(color: .black.opacity(0.08), radius: 3, y: 2)
                    .padding(2)
            }
            .frame(width: 44, height: 26)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Tag chip

struct Chip: View {
    enum Style { case neutral, active, warn }
    let text: String
    var icon: (() -> AnyView)? = nil
    var style: Style = .neutral

    private var bg: Color {
        switch style {
        case .neutral: DesignColor.ink.opacity(0.06)
        case .active: DesignColor.ink
        case .warn: DesignColor.accent.opacity(0.1)
        }
    }
    private var fg: Color {
        switch style {
        case .neutral: DesignColor.ink
        case .active: DesignColor.bg
        case .warn: DesignColor.accent
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            if let icon { icon() }
            Text(text)
                .font(.system(size: 12, weight: .semibold))
        }
        .padding(.horizontal, 11)
        .frame(height: 26)
        .background(Capsule().fill(bg))
        .foregroundStyle(fg)
    }
}

// MARK: - Primary button

struct PrimaryButton: View {
    enum Style { case primary, destructive, ghost, light }
    let title: String
    var icon: (() -> AnyView)? = nil
    var style: Style = .primary
    var disabled: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let icon { icon() }
                Text(title)
                    .font(.system(size: 17, weight: .bold))
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(background)
            .foregroundStyle(foreground)
            .clipShape(Capsule())
            .opacity(disabled ? 0.35 : 1)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private var background: Color {
        switch style {
        case .primary: DesignColor.ink
        case .destructive: DesignColor.accent
        case .ghost: .clear
        case .light: Color(hex: 0xF2F2F2)
        }
    }
    private var foreground: Color {
        switch style {
        case .primary: DesignColor.bg
        case .destructive: .white
        case .ghost: DesignColor.muted
        case .light: DesignColor.alarmBg
        }
    }
}

// MARK: - Text link

struct TextLink: View {
    let title: String
    var color: Color = DesignColor.muted
    var disabled: Bool = false
    var alignment: HorizontalAlignment = .center
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(disabled ? color.opacity(0.25) : color)
                .frame(maxWidth: .infinity, alignment: alignmentToAlignment(alignment))
                .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private func alignmentToAlignment(_ a: HorizontalAlignment) -> Alignment {
        switch a {
        case .leading: return .leading
        case .trailing: return .trailing
        default: return .center
        }
    }
}

// MARK: - Topbar

struct TagAvatarStack: View {
    let count: Int
    private let tiles: [Color] = [
        Color(hex: 0x2B2A27),
        Color(hex: 0x4A4641),
        Color(hex: 0x8A8780),
        Color(hex: 0x1A1A1C),
        Color(hex: 0x363432)
    ]

    var body: some View {
        HStack(spacing: -8) {
            ForEach(0..<min(count, 5), id: \.self) { i in
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(LinearGradient(
                        colors: [tiles[i % tiles.count],
                                 tiles[(i + 2) % tiles.count]],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 30, height: 30)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(DesignColor.card, lineWidth: 2))
            }
        }
        .padding(3)
        .background(Capsule().fill(DesignColor.card))
        .overlay(Capsule().stroke(DesignColor.ink.opacity(0.04), lineWidth: 1))
    }
}

struct Topbar<Trailing: View>: View {
    var leading: AnyView? = nil
    let trailing: Trailing
    init(@ViewBuilder trailing: () -> Trailing) {
        self.leading = nil
        self.trailing = trailing()
    }
    init(leading: AnyView?, @ViewBuilder trailing: () -> Trailing) {
        self.leading = leading
        self.trailing = trailing()
    }

    var body: some View {
        HStack {
            if let leading { leading } else { TagAvatarStack(count: 5) }
            Spacer(minLength: 0)
            trailing
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }
}

struct CircleButton: View {
    enum Style { case light, dark, red }
    let style: Style
    let icon: AnyView
    var action: () -> Void = {}

    var bg: Color {
        switch style {
        case .light: DesignColor.card
        case .dark: DesignColor.active
        case .red: DesignColor.accent
        }
    }
    var fg: Color {
        switch style {
        case .light: DesignColor.ink
        case .dark: DesignColor.onActive
        case .red: .white
        }
    }

    var body: some View {
        Button(action: action) {
            ZStack { icon }
                .frame(width: 44, height: 44)
                .background(Circle().fill(bg))
                .overlay(Circle().stroke(DesignColor.ink.opacity(0.04), lineWidth: 1))
                .foregroundStyle(fg)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Bottom nav

enum BottomNavTab: String, Hashable { case search, home, tags, history }

struct BottomNav: View {
    @Binding var active: BottomNavTab
    var darkContext: Bool = false

    private let items: [(BottomNavTab, AnyView)] = [
        (.search, AnyView(AppIcon.search(size: 20))),
        (.home,   AnyView(AppIcon.clock(size: 22))),
        (.tags,   AnyView(AppIcon.tag(size: 20))),
        (.history, AnyView(AppIcon.history(size: 20)))
    ]

    var body: some View {
        HStack(spacing: 10) {
            ForEach(items, id: \.0) { tab, icon in
                Button {
                    active = tab
                } label: {
                    icon
                        .frame(width: 52, height: 52)
                        .background(
                            Circle().fill(
                                active == tab
                                    ? (darkContext ? DesignColor.accent : DesignColor.active)
                                    : (darkContext ? Color(hex: 0x1A1A1C) : DesignColor.card)
                            )
                        )
                        .foregroundStyle(
                            active == tab
                                ? (darkContext ? .white : DesignColor.onActive)
                                : (darkContext ? Color(hex: 0xF2F2F2) : DesignColor.ink)
                        )
                        .shadow(color: darkContext ? .clear : DesignColor.ink.opacity(0.08),
                                radius: 12, y: 8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 24)
    }
}

// MARK: - NFC pulsing rings

struct PulsingNFCRing: View {
    var ringColor: Color = DesignColor.accent
    var coreBackground: Color = DesignColor.accent
    var coreForeground: Color = .white
    var coreSize: CGFloat = 130
    var size: CGFloat = 220
    var iconSize: CGFloat = 64

    @State private var pulse = false

    var body: some View {
        ZStack {
            ForEach(0..<3) { i in
                Circle()
                    .stroke(ringColor, lineWidth: 2)
                    .frame(width: size, height: size)
                    .scaleEffect(pulse ? 1.4 : 0.7)
                    .opacity(pulse ? 0 : 0.8)
                    .animation(
                        .easeInOut(duration: 1.4)
                        .repeatForever(autoreverses: false)
                        .delay(Double(i) * 0.45),
                        value: pulse
                    )
            }
            Circle()
                .fill(coreBackground)
                .frame(width: coreSize, height: coreSize)
                .shadow(color: DesignColor.accent.opacity(0.35), radius: 25, y: 15)
                .overlay(
                    AppIcon.nfc(size: iconSize)
                        .foregroundStyle(coreForeground)
                )
        }
        .onAppear { pulse = true }
    }
}

/// Quieter version used in the tag-programming flow.
struct PulsingTagRing: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            ForEach(0..<3) { i in
                Circle()
                    .stroke(DesignColor.ink.opacity(0.18), lineWidth: 1.5)
                    .frame(width: 200, height: 200)
                    .scaleEffect(pulse ? 1.3 : 0.7)
                    .opacity(pulse ? 0 : 0.5)
                    .animation(
                        .easeInOut(duration: 2)
                        .repeatForever(autoreverses: false)
                        .delay(Double(i) * 0.5),
                        value: pulse
                    )
            }
            Circle()
                .fill(DesignColor.ink)
                .frame(width: 110, height: 110)
                .overlay(
                    AppIcon.nfc(size: 56)
                        .foregroundStyle(DesignColor.bg)
                )
        }
        .onAppear { pulse = true }
    }
}

// MARK: - Warning banner

struct WarningBanner: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            AppIcon.warn(size: 16)
            Text(text)
                .font(.system(size: 13, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(DesignColor.accent.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(DesignColor.accent.opacity(0.18), lineWidth: 1)
                )
        )
        .foregroundStyle(DesignColor.accent)
    }
}
