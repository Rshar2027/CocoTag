import SwiftUI
import SwiftData

struct AlarmListView: View {
    @Environment(\.modelContext) private var context
    @Environment(AlarmScheduler.self) private var scheduler
    @Query(sort: [SortDescriptor(\Alarm.hour), SortDescriptor(\Alarm.minute)])
    private var alarms: [Alarm]
    @Query private var tags: [NFCTag]

    @State private var editingAlarm: Alarm?
    @State private var creatingAlarm = false
    @Binding var simulateFire: Bool

    var body: some View {
        VStack(spacing: 0) {
            Topbar {
                CircleButton(style: .light, icon: AnyView(AppIcon.plus(size: 20))) {
                    creatingAlarm = true
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Alarms")
                    .font(.system(size: 38, weight: .heavy))
                    .tracking(-1)
                if !alarms.isEmpty {
                    Text("\(alarms.count)")
                        .font(.system(size: 38, weight: .heavy))
                        .foregroundStyle(DesignColor.muted2)
                }
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 18)

            ScrollView {
                VStack(spacing: 10) {
                    if !alarms.isEmpty {
                        Button {
                            simulateFire = true
                        } label: {
                            Text("▶ Simulate the next alarm firing")
                                .font(.system(size: 12, weight: .bold))
                                .tracking(0.7)
                                .textCase(.uppercase)
                                .foregroundStyle(DesignColor.accent)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.bottom, 4)
                        }
                        .buttonStyle(.plain)
                    }

                    if alarms.isEmpty {
                        emptyState
                    } else {
                        ForEach(alarms) { alarm in
                            AlarmRow(
                                alarm: alarm,
                                onToggle: { toggle(alarm) },
                                onTap: { editingAlarm = alarm }
                            )
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 130)
            }
            .scrollIndicators(.hidden)
        }
        .background(DesignColor.bg.ignoresSafeArea())
        .sheet(item: $editingAlarm) { alarm in
            AlarmEditorView(mode: .edit(alarm))
        }
        .sheet(isPresented: $creatingAlarm) {
            AlarmEditorView(mode: .new)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle().fill(DesignColor.card).frame(width: 64, height: 64)
                AppIcon.clock(size: 26).foregroundStyle(DesignColor.muted)
            }
            Text("No alarms yet")
                .font(.system(size: 18, weight: .bold))
            Text("Tap + to schedule the first one.\nYou'll need an NFC tag to dismiss it.")
                .font(.system(size: 14))
                .foregroundStyle(DesignColor.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    private func toggle(_ alarm: Alarm) {
        alarm.isActive.toggle()
        try? context.save()
        Task { await scheduler.reschedule(all: alarms) }
    }
}

// MARK: - Row

struct AlarmRow: View {
    @Bindable var alarm: Alarm
    let onToggle: () -> Void
    let onTap: () -> Void

    /// First alarm in the design is rendered with the dark "active accent" style.
    /// Per design: only the next-up alarm gets this treatment.
    var darkAccent: Bool = false

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(alarm.timeString)
                            .font(.system(size: 42, weight: .heavy))
                            .tracking(-1.5)
                            .monospacedDigit()
                        Text(alarm.repeatDays.displayLabel)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(
                                darkAccent
                                ? Color.white.opacity(0.55)
                                : DesignColor.muted
                            )
                    }
                    Text(alarm.label)
                        .font(.system(size: 17, weight: .semibold))
                    HStack(spacing: 8) {
                        DayPills(active: alarm.repeatDays, dark: darkAccent)
                        if alarm.allowedTagIDs.isEmpty == false {
                            // We show the count rather than individual nicknames,
                            // since the row gets crowded fast.
                            Chip(text: "\(alarm.allowedTagIDs.count) tag" + (alarm.allowedTagIDs.count == 1 ? "" : "s"))
                        } else {
                            Chip(text: "Any tag")
                        }
                    }
                }
                Spacer()
                AppToggle(
                    isOn: Binding(get: { alarm.isActive }, set: { _ in onToggle() }),
                    tint: darkAccent ? DesignColor.accent : DesignColor.active,
                    dark: darkAccent
                )
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(darkAccent ? DesignColor.active : DesignColor.card)
            )
            .foregroundStyle(darkAccent ? DesignColor.onActive : DesignColor.ink)
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(DesignColor.ink.opacity(0.04), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
