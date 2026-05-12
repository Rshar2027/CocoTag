import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AlarmScheduler.self) private var scheduler

    @AppStorage("settings.haptics") private var haptics: Bool = true
    @AppStorage("settings.allowSnooze") private var allowSnooze: Bool = false
    @AppStorage("settings.selectedSound") private var selectedSound: String = "marimba"

    private let sounds = ["marimba", "radar", "beacon", "chimes", "old_phone"]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                CircleButton(style: .light, icon: AnyView(AppIcon.chevLeft(size: 16))) {
                    dismiss()
                }
                Spacer()
                EyebrowText(text: "Settings")
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.horizontal, 22)
            .padding(.top, 14)
            .padding(.bottom, 14)

            HStack {
                Text("Settings")
                    .font(.system(size: 38, weight: .heavy))
                    .tracking(-1)
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 18)

            ScrollView {
                VStack(spacing: 16) {
                    permissionsSection
                    soundSection
                    behaviorSection

                    Text("NFC ALARM · v0.1.0 · Privacy")
                        .font(.system(size: 11))
                        .foregroundStyle(DesignColor.muted2)
                        .padding(.top, 22)
                        .padding(.bottom, 12)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(DesignColor.bg.ignoresSafeArea())
        .task { await scheduler.refreshStatus() }
    }

    // MARK: - Permissions

    private var permissionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("Permissions")
            VStack(spacing: 0) {
                SettingsRow(
                    title: "Notifications",
                    detail: detailForAuthorization,
                    detailColor: detailColorForAuthorization,
                    trailing: { AnyView(authorizationTrailing) }
                )
                Divider().opacity(0.4)
                SettingsRow(
                    title: "Critical alerts",
                    detail: scheduler.criticalAlertsAllowed ? "Allowed" : "Required — denied",
                    detailColor: scheduler.criticalAlertsAllowed ? DesignColor.ink : DesignColor.accent,
                    trailing: {
                        AnyView(
                            scheduler.criticalAlertsAllowed
                            ? AnyView(AppIcon.check(size: 18).foregroundStyle(DesignColor.ink))
                            : AnyView(fixButton)
                        )
                    }
                )
            }
            .padding(.horizontal, 18)
            .cardStyle()
        }
    }

    private var detailForAuthorization: String {
        switch scheduler.permissionStatus {
        case .authorized: "Allowed"
        case .denied: "Denied"
        case .notDetermined: "Not asked yet"
        case .provisional: "Provisional"
        case .ephemeral: "Ephemeral"
        @unknown default: "Unknown"
        }
    }

    private var detailColorForAuthorization: Color {
        scheduler.permissionStatus == .authorized ? DesignColor.ink : DesignColor.accent
    }

    private var authorizationTrailing: some View {
        Group {
            if scheduler.permissionStatus == .authorized {
                AppIcon.check(size: 18).foregroundStyle(DesignColor.ink)
            } else {
                Button("Fix") {
                    Task { _ = await scheduler.requestPermission() }
                }
                .font(.system(size: 12, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(DesignColor.ink.opacity(0.06)))
            }
        }
    }

    private var fixButton: some View {
        Button("Fix") {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
        .font(.system(size: 12, weight: .semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(DesignColor.ink.opacity(0.06)))
        .foregroundStyle(DesignColor.ink)
    }

    // MARK: - Sound

    private var soundSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("Sound")
            VStack(spacing: 0) {
                ForEach(sounds, id: \.self) { name in
                    SettingsRow(
                        title: name.replacingOccurrences(of: "_", with: " ").capitalized,
                        titleWeight: name == selectedSound ? .bold : .medium,
                        trailing: {
                            AnyView(
                                name == selectedSound
                                ? AnyView(AppIcon.check(size: 16))
                                : AnyView(
                                    Button("Preview") {}
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(DesignColor.muted)
                                )
                            )
                        },
                        onTap: { selectedSound = name }
                    )
                    if name != sounds.last { Divider().opacity(0.4) }
                }
            }
            .padding(.horizontal, 18)
            .cardStyle()
        }
    }

    // MARK: - Behavior

    private var behaviorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("Behavior")
            VStack(spacing: 0) {
                SettingsRow(
                    title: "Allow snooze",
                    subtitle: "Off by default. Defeats the point.",
                    trailing: { AnyView(AppToggle(isOn: $allowSnooze)) }
                )
                Divider().opacity(0.4)
                SettingsRow(
                    title: "Haptics",
                    trailing: { AnyView(AppToggle(isOn: $haptics)) }
                )
                Divider().opacity(0.4)
                SettingsRow(
                    title: "Appearance",
                    detail: "Auto",
                    trailing: { AnyView(EmptyView()) }
                )
            }
            .padding(.horizontal, 18)
            .cardStyle()
        }
    }

    // MARK: - Helpers

    private func sectionHeader(_ text: String) -> some View {
        EyebrowText(text: text)
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
    }
}

private struct SettingsRow: View {
    var title: String
    var subtitle: String? = nil
    var detail: String? = nil
    var detailColor: Color = DesignColor.muted
    var titleWeight: Font.Weight = .medium
    let trailing: () -> AnyView
    var onTap: (() -> Void)? = nil

    var body: some View {
        Button(action: { onTap?() }) {
            HStack(alignment: subtitle == nil ? .center : .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 15, weight: titleWeight))
                        .foregroundStyle(DesignColor.ink)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(DesignColor.muted)
                            .lineSpacing(2)
                            .frame(maxWidth: 220, alignment: .leading)
                    }
                    if let detail {
                        Text(detail)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(detailColor)
                    }
                }
                Spacer()
                trailing()
            }
            .padding(.vertical, 16)
        }
        .buttonStyle(.plain)
        .disabled(onTap == nil)
    }
}
