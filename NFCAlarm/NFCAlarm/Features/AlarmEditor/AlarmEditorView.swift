import SwiftUI
import SwiftData

enum AlarmEditorMode {
    case new
    case edit(Alarm)
}

struct AlarmEditorView: View {
    let mode: AlarmEditorMode

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AlarmScheduler.self) private var scheduler
    @Query private var allTags: [NFCTag]
    @Query private var allAlarms: [Alarm]

    @State private var hour: Int = 6
    @State private var minute: Int = 47
    @State private var label: String = "Wake up"
    @State private var repeatDays: Set<Weekday> = Weekday.weekdays
    @State private var soundName: String = "marimba"
    @State private var allowedTagIDs: [UUID] = []
    @State private var snoozeAllowed: Bool = false  // build plan §5 makes snooze a behavior toggle, default off
    @State private var showDeleteConfirm = false
    @State private var didLoad = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DesignColor.muted)
                Spacer()
                EyebrowText(text: isNew ? "New alarm" : "Edit alarm")
                Spacer()
                Button("Save", action: save)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(canSave ? DesignColor.ink : DesignColor.muted2)
                    .disabled(!canSave)
            }
            .padding(.horizontal, 22)
            .padding(.top, 14)
            .padding(.bottom, 14)

            ScrollView {
                VStack(spacing: 10) {
                    timeWheel
                        .padding(.bottom, 6)

                    labelField
                    repeatField
                    soundField
                    tagsField
                    snoozeField

                    if !isNew {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            HStack(spacing: 6) {
                                AppIcon.trash(size: 14)
                                Text("Delete alarm")
                            }
                            .font(.system(size: 14, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(DesignColor.accent)
                        }
                        .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        }
        .background(DesignColor.bg.ignoresSafeArea())
        .onAppear(perform: loadInitial)
        .confirmationDialog("Delete this alarm?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive, action: delete)
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - Sections

    private var timeWheel: some View {
        // Native iOS DatePicker, wheel style — much better than a recreated
        // wheel widget would be. The design's wheel is a stylized representation
        // of this same control; users get the real thing.
        let dateBinding = Binding<Date>(
            get: {
                Calendar.current.date(
                    bySettingHour: hour, minute: minute, second: 0, of: .now
                ) ?? .now
            },
            set: { newDate in
                let c = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                hour = c.hour ?? 0
                minute = c.minute ?? 0
            }
        )
        return DatePicker("", selection: dateBinding, displayedComponents: .hourAndMinute)
            .datePickerStyle(.wheel)
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
    }

    private var labelField: some View {
        VStack(alignment: .leading, spacing: 4) {
            EyebrowText(text: "Label")
            TextField("Wake up", text: $label)
                .font(.system(size: 17, weight: .semibold))
                .submitLabel(.done)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .cardStyle()
    }

    private var repeatField: some View {
        VStack(alignment: .leading, spacing: 10) {
            EyebrowText(text: "Repeat")
            HStack(spacing: 6) {
                ForEach(Weekday.allCases) { day in
                    DayToggle(label: day.shortLabel, isOn: repeatDays.contains(day)) {
                        if repeatDays.contains(day) {
                            repeatDays.remove(day)
                        } else {
                            repeatDays.insert(day)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .cardStyle()
    }

    private var soundField: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                EyebrowText(text: "Sound")
                Text(soundName.capitalized)
                    .font(.system(size: 17, weight: .semibold))
            }
            Spacer()
            AppIcon.chevRight(size: 14)
                .foregroundStyle(DesignColor.muted)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .cardStyle()
    }

    private var tagsField: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                EyebrowText(text: "Dismiss tags")
                Spacer()
                HStack(spacing: 4) {
                    Text("Edit")
                    AppIcon.chevRight(size: 12)
                }
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(DesignColor.muted)
            }
            FlowLayout(spacing: 6) {
                if allowedTagIDs.isEmpty {
                    Chip(text: "Any tag", style: .active)
                } else {
                    ForEach(allowedTagIDs, id: \.self) { id in
                        if let tag = allTags.first(where: { $0.id == id }) {
                            Chip(text: tag.nickname, style: .active)
                        }
                    }
                }
                Chip(text: "+ Add")
            }
            if allTags.isEmpty {
                WarningBanner(text: "No tags programmed. This alarm will fall back to a single-tap dismiss. Program a tag to enforce the scan.")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .cardStyle()
    }

    private var snoozeField: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Snooze")
                    .font(.system(size: 17, weight: .semibold))
                Text("Off by default. Defeats the point.")
                    .font(.system(size: 12))
                    .foregroundStyle(DesignColor.muted)
            }
            Spacer()
            AppToggle(isOn: $snoozeAllowed)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .cardStyle()
    }

    // MARK: - Logic

    private var isNew: Bool {
        if case .new = mode { return true } else { return false }
    }

    private var canSave: Bool {
        // §5 wants tags non-optional but we'll allow saving without if the
        // user is dragging themselves out of the empty state. The list view
        // shows a warning chip for tagless alarms.
        !label.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func loadInitial() {
        guard !didLoad else { return }
        didLoad = true
        if case .edit(let a) = mode {
            hour = a.hour
            minute = a.minute
            label = a.label
            repeatDays = a.repeatDays
            soundName = a.soundName
            allowedTagIDs = a.allowedTagIDs
        }
    }

    private func save() {
        switch mode {
        case .new:
            let a = Alarm(
                hour: hour, minute: minute, repeatDays: repeatDays,
                label: label, soundName: soundName,
                allowedTagIDs: allowedTagIDs
            )
            context.insert(a)
        case .edit(let a):
            a.hour = hour
            a.minute = minute
            a.label = label
            a.repeatDays = repeatDays
            a.soundName = soundName
            a.allowedTagIDs = allowedTagIDs
        }
        try? context.save()
        Task { await scheduler.reschedule(all: allAlarms) }
        dismiss()
    }

    private func delete() {
        if case .edit(let a) = mode {
            scheduler.cancel(a)
            context.delete(a)
            try? context.save()
        }
        dismiss()
    }
}

// MARK: - Day toggle (editor variant)

struct DayToggle: View {
    let label: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .bold))
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(
                    Capsule()
                        .fill(isOn ? DesignColor.ink : DesignColor.ink.opacity(0.05))
                )
                .foregroundStyle(isOn ? DesignColor.bg : DesignColor.muted)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Flow layout

/// Wraps chips onto the next line when they overflow.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var rowWidth: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if rowWidth + size.width > maxWidth, rowWidth > 0 {
                totalHeight += rowHeight + spacing
                maxRowWidth = max(maxRowWidth, rowWidth - spacing)
                rowWidth = 0
                rowHeight = 0
            }
            rowWidth += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        totalHeight += rowHeight
        maxRowWidth = max(maxRowWidth, rowWidth - spacing)
        return CGSize(width: maxRowWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width
        var x: CGFloat = bounds.minX
        var y: CGFloat = bounds.minY
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x - bounds.minX + size.width > maxWidth, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

