import SwiftUI
import SwiftData

/// Active alarm screen. Build plan §7 + §8.
///
/// States:
///   - .ringing — scan is the only happy path. After 60s the "I can't find
///     my tag" link unlocks.
///   - .wrongTag — flash red briefly, return to ringing.
///   - .confirmingEscape — sheet asks user to confirm the 5-min countdown.
///   - .escaping — 5-min countdown; audio volume escalates every 60s.
///   - .confession — logged event; "OK" returns to home.
struct ActiveAlarmView: View {
    let alarm: Alarm
    let firedAt: Date
    var onDismissed: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(AudioEngine.self) private var audio
    @Query private var tags: [NFCTag]
    @Query private var pastEvents: [DismissEvent]

    @State private var phase: Phase = .ringing
    @State private var elapsedSec: Int = 0
    @State private var escapeRemaining: Int = 300
    @State private var wrongFlash: Bool = false
    @State private var nfcService = NFCService()
    @State private var showConfirm = false
    @State private var ringingTimer: Timer?
    @State private var escapeTimer: Timer?

    enum Phase { case ringing, escaping, confession }

    var body: some View {
        ZStack {
            (wrongFlash ? DesignColor.alarmRedBg : DesignColor.alarmBg)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.2), value: wrongFlash)

            VStack(spacing: 0) {
                header
                switch phase {
                case .ringing: ringingContent
                case .escaping: escapingContent
                case .confession: confessionContent
                }
                Spacer(minLength: 0)
                footer
            }
        }
        .foregroundStyle(.white)
        .onAppear(perform: startRinging)
        .onDisappear(perform: cleanUp)
        .sheet(isPresented: $showConfirm) {
            EscapeConfirmSheet(
                onCancel: { showConfirm = false },
                onConfirm: { showConfirm = false; startEscape() }
            )
            .presentationDetents([.height(280)])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color(hex: 0x1A1A1C))
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 6) {
                EyebrowText(
                    text: alarm.label.isEmpty ? "Alarm" : alarm.label,
                    color: Color.white.opacity(0.45)
                )
                Text(currentTimeString)
                    .font(.system(size: 56, weight: .heavy))
                    .tracking(-2)
                    .monospacedDigit()
            }
            Spacer()
            statusPill
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }

    private var statusPill: some View {
        let (label, bg, fg): (String, Color, Color) = {
            if wrongFlash { return ("Wrong tag", DesignColor.accent, .white) }
            switch phase {
            case .escaping: return ("Escalating", DesignColor.accent, .white)
            case .confession: return ("Escape used", DesignColor.accent, .white)
            case .ringing: return ("Ringing", DesignColor.accent.opacity(0.16), DesignColor.accent)
            }
        }()
        return Text(label)
            .font(.system(size: 11, weight: .bold))
            .tracking(0.7)
            .textCase(.uppercase)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(bg))
            .foregroundStyle(fg)
    }

    private var ringingContent: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 56)
            PulsingNFCRing(
                ringColor: DesignColor.accent,
                coreBackground: wrongFlash ? .white : DesignColor.accent,
                coreForeground: wrongFlash ? DesignColor.accent : .white
            )
            .padding(.bottom, 24)

            Text(wrongFlash ? "That isn't the right tag." : "Scan your tag to stop the alarm.")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer(minLength: 30)

            VStack(spacing: 2) {
                EyebrowText(text: "Ringing for", color: .white.opacity(0.4))
                Text(elapsedString)
                    .font(.system(size: 32, weight: .heavy))
                    .tracking(-1.2)
                    .monospacedDigit()
            }
            .padding(.bottom, 18)
        }
    }

    private var escapingContent: some View {
        VStack(spacing: 14) {
            Spacer()
            EyebrowText(text: "Alarm escalating in", color: .white.opacity(0.55))
            Text(escapeString)
                .font(.system(size: 140, weight: .heavy))
                .tracking(-7)
                .foregroundStyle(DesignColor.accent)
                .monospacedDigit()
            Text("Audio is getting louder.\nYou can still scan to bail.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }

    private var confessionContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            EyebrowText(text: "Escape used", color: .white.opacity(0.45))
                .padding(.horizontal, 28)
                .padding(.top, 60)
            Text("#\(escapesThisWeek)")
                .font(.system(size: 180, weight: .black))
                .tracking(-10)
                .foregroundStyle(DesignColor.accent)
                .padding(.horizontal, 28)
                .padding(.top, 12)
            Text(confessionCopy)
                .font(.system(size: 22, weight: .semibold))
                .tracking(-0.5)
                .padding(.horizontal, 28)
                .padding(.top, 8)

            HStack(spacing: 14) {
                ConfessionStat(label: "Avg. dismiss this month", value: averageDismissThisMonth)
                ConfessionStat(label: "Escapes this month", value: "\(escapesThisMonth)")
            }
            .padding(.horizontal, 28)
            .padding(.top, 36)

            Text("Logged at \(loggedAtString), 5 min after the alarm fired. Alarm: \"\(alarm.label)\".")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.5))
                .lineSpacing(2)
                .padding(.horizontal, 28)
                .padding(.top, 36)
            Spacer()
        }
    }

    private var footer: some View {
        Group {
            switch phase {
            case .ringing:
                VStack(spacing: 10) {
                    PrimaryButton(
                        title: "Scan tag",
                        icon: { AnyView(AppIcon.nfc(size: 20).foregroundStyle(.white)) },
                        style: .destructive
                    ) {
                        triggerScan()
                    }
                    TextLink(
                        title: escapeUnlocked
                            ? "I can't find my tag"
                            : "I can't find my tag · available in \(escapeUnlockCountdown)",
                        color: .white.opacity(0.45),
                        disabled: !escapeUnlocked
                    ) {
                        showConfirm = true
                    }
                }
            case .escaping:
                PrimaryButton(
                    title: "Scan tag",
                    icon: { AnyView(AppIcon.nfc(size: 20).foregroundStyle(.white)) },
                    style: .destructive
                ) {
                    triggerScan()
                }
            case .confession:
                PrimaryButton(title: "OK", style: .light, action: onDismissed)
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 36)
    }

    // MARK: - Computed display

    private var currentTimeString: String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: .now)
    }

    private var elapsedString: String {
        let m = elapsedSec / 60
        let s = elapsedSec % 60
        return String(format: "%02d:%02d", m, s)
    }

    private var escapeString: String {
        let m = escapeRemaining / 60
        let s = escapeRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }

    private var escapeUnlocked: Bool {
        // Build plan §8.5: disabled for first 60s.
        elapsedSec >= 60
    }

    private var escapeUnlockCountdown: String {
        let remaining = max(0, 60 - elapsedSec)
        let m = remaining / 60
        let s = remaining % 60
        return "\(m):\(String(format: "%02d", s))"
    }

    private var escapesThisWeek: Int {
        let cal = Calendar.current
        let weekStart = cal.date(byAdding: .day, value: -7, to: .now) ?? .now
        return pastEvents
            .filter { $0.firedAt >= weekStart && $0.isEscape }
            .count + 1 // include current event
    }

    private var escapesThisMonth: Int {
        let cal = Calendar.current
        let monthStart = cal.date(byAdding: .day, value: -30, to: .now) ?? .now
        return pastEvents
            .filter { $0.firedAt >= monthStart && $0.isEscape }
            .count + 1
    }

    private var averageDismissThisMonth: String {
        let cal = Calendar.current
        let monthStart = cal.date(byAdding: .day, value: -30, to: .now) ?? .now
        let recent = pastEvents.filter { $0.firedAt >= monthStart && !$0.isEscape }
        guard !recent.isEmpty else { return "—" }
        let avg = recent.map(\.secondsToDismiss).reduce(0, +) / recent.count
        return "\(avg / 60):\(String(format: "%02d", avg % 60))"
    }

    private var confessionCopy: String {
        let n = escapesThisWeek
        return "You gave up. This is\nyour \(ordinal(n)) escape this week."
    }

    private func ordinal(_ n: Int) -> String {
        let s = n % 100
        if (11...13).contains(s) { return "\(n)th" }
        switch n % 10 {
        case 1: return "\(n)st"
        case 2: return "\(n)nd"
        case 3: return "\(n)rd"
        default: return "\(n)th"
        }
    }

    private var loggedAtString: String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: .now)
    }

    // MARK: - Timers + audio

    private func startRinging() {
        elapsedSec = Int(Date.now.timeIntervalSince(firedAt))
        audio.start(soundName: alarm.soundName)
        ringingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in elapsedSec += 1 }
        }
    }

    private func startEscape() {
        phase = .escaping
        escapeRemaining = 300
        ringingTimer?.invalidate()
        ringingTimer = nil
        audio.setEscalation(step: 1)
        escapeTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in
                escapeRemaining -= 1
                let elapsedInEscape = 300 - escapeRemaining
                let step = max(1, min(5, elapsedInEscape / 60 + 1))
                audio.setEscalation(step: step)
                if escapeRemaining <= 0 {
                    finishEscape()
                }
            }
        }
    }

    private func finishEscape() {
        escapeTimer?.invalidate()
        escapeTimer = nil
        audio.stop()
        logEscape()
        phase = .confession
    }

    private func logEscape() {
        let event = DismissEvent(
            alarmID: alarm.id,
            alarmLabel: alarm.label,
            firedAt: firedAt,
            dismissedAt: .now,
            dismissMethod: .escapeHatch,
            tagNickname: nil,
            secondsToDismiss: 300
        )
        context.insert(event)
        try? context.save()
    }

    private func cleanUp() {
        ringingTimer?.invalidate()
        escapeTimer?.invalidate()
        audio.stop()
    }

    // MARK: - NFC scan

    private func triggerScan() {
        Task { @MainActor in
            do {
                let id = try await nfcService.readTagUUID()
                let registered = Set(tags.map(\.id))
                if alarm.acceptsTagID(id, registeredIDs: registered) {
                    if let tag = tags.first(where: { $0.id == id }) {
                        tag.recordUse()
                    }
                    let event = DismissEvent(
                        alarmID: alarm.id,
                        alarmLabel: alarm.label,
                        firedAt: firedAt,
                        dismissedAt: .now,
                        dismissMethod: .tag(id),
                        tagNickname: tags.first(where: { $0.id == id })?.nickname,
                        secondsToDismiss: Int(Date.now.timeIntervalSince(firedAt))
                    )
                    context.insert(event)
                    try? context.save()
                    audio.stop()
                    onDismissed()
                } else {
                    flashWrong()
                }
            } catch {
                flashWrong()
            }
        }
    }

    private func flashWrong() {
        wrongFlash = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            wrongFlash = false
        }
    }
}

// MARK: - Confession stat tile

private struct ConfessionStat: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 10.5, weight: .bold))
                .tracking(0.7)
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.45))
            Text(value)
                .font(.system(size: 28, weight: .heavy))
                .tracking(-1)
                .monospacedDigit()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
    }
}

// MARK: - Escape confirm sheet

private struct EscapeConfirmSheet: View {
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Start escape timer?")
                .font(.system(size: 22, weight: .heavy))
                .tracking(-0.5)
                .foregroundStyle(.white)
                .padding(.bottom, 6)

            Text("The alarm will get louder over the next 5 minutes. You can scan your tag any time to stop it. This will be logged in your history.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.6))
                .lineSpacing(2)
                .padding(.bottom, 22)

            VStack(spacing: 10) {
                PrimaryButton(title: "Start 5-minute escape", style: .destructive, action: onConfirm)
                PrimaryButton(title: "Cancel", style: .ghost) {
                    onCancel()
                }
                .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 20)
        .padding(.bottom, 36)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
