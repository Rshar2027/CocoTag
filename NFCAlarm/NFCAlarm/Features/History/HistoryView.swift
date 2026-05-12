import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \DismissEvent.firedAt, order: .reverse) private var events: [DismissEvent]

    var body: some View {
        VStack(spacing: 0) {
            Topbar { Color.clear.frame(width: 44, height: 44) }

            HStack {
                Text("History")
                    .font(.system(size: 38, weight: .heavy))
                    .tracking(-1)
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 18)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    weekSummary
                    ForEach(groupedByDay(), id: \.label) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            EyebrowText(text: group.label)
                                .padding(.horizontal, 4)
                            VStack(spacing: 0) {
                                ForEach(Array(group.events.enumerated()), id: \.offset) { pair in
                                    let (idx, event) = pair
                                    HistoryRow(event: event)
                                    if idx < group.events.count - 1 {
                                        Divider().opacity(0.4)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 4)
                            .cardStyle()
                        }
                    }
                    if events.isEmpty {
                        Text("Nothing yet. The next alarm will land here.")
                            .font(.system(size: 14))
                            .foregroundStyle(DesignColor.muted)
                            .padding(.top, 40)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 130)
            }
            .scrollIndicators(.hidden)
        }
        .background(DesignColor.bg.ignoresSafeArea())
    }

    private var weekSummary: some View {
        let cal = Calendar.current
        let weekStart = cal.date(byAdding: .day, value: -7, to: .now) ?? .now
        let weekEvents = events.filter { $0.firedAt >= weekStart }
        let escapes = weekEvents.filter(\.isEscape).count
        let nonEscape = weekEvents.filter { !$0.isEscape }
        let avg = nonEscape.isEmpty
            ? "—"
            : "\(nonEscape.map(\.secondsToDismiss).reduce(0,+) / nonEscape.count / 60):\(String(format: "%02d", nonEscape.map(\.secondsToDismiss).reduce(0,+) / nonEscape.count % 60))"

        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        let range = "\(formatter.string(from: weekStart)) → \(formatter.string(from: .now))"

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                EyebrowText(text: "This week")
                Spacer()
                Text(range)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(DesignColor.muted2)
            }
            HStack(spacing: 10) {
                SummaryStat(label: "Alarms", value: "\(weekEvents.count)")
                SummaryStat(label: "Avg.", value: avg)
                SummaryStat(label: "Escapes", value: "\(escapes)", tone: escapes > 0 ? .red : .normal)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .cardStyle()
    }

    private func groupedByDay() -> [(label: String, events: [DismissEvent])] {
        let cal = Calendar.current
        let groups = Dictionary(grouping: events) { e in
            cal.startOfDay(for: e.firedAt)
        }
        let f = DateFormatter()
        f.dateFormat = "EEE · MMM d"
        return groups
            .sorted { $0.key > $1.key }
            .map { date, events in
                let label: String = {
                    if cal.isDateInToday(date) { return "Today" }
                    if cal.isDateInYesterday(date) { return "Yesterday" }
                    return f.string(from: date)
                }()
                return (label, events)
            }
    }
}

private struct HistoryRow: View {
    let event: DismissEvent

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(event.alarmLabel)
                    .font(.system(size: 14, weight: .semibold))
                Text(event.methodDisplay)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(DesignColor.muted)
            }
            Spacer()
            Text(event.durationDisplay)
                .font(.system(size: 15, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(event.isEscape ? DesignColor.accent : DesignColor.ink)
        }
        .padding(.vertical, 14)
    }
}

private struct SummaryStat: View {
    enum Tone { case normal, red }
    let label: String
    let value: String
    var tone: Tone = .normal

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10.5, weight: .bold))
                .tracking(0.7)
                .textCase(.uppercase)
                .foregroundStyle(DesignColor.muted)
            Text(value)
                .font(.system(size: 28, weight: .heavy))
                .tracking(-1)
                .monospacedDigit()
                .foregroundStyle(tone == .red ? DesignColor.accent : DesignColor.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
