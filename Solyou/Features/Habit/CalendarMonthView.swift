import SolyouCore
import SwiftUI

struct CalendarMonthView: View {
    var evaluation: StreakEvaluation
    var start: DayStamp

    @State private var monthDate: Date

    init(evaluation: StreakEvaluation, start: DayStamp) {
        self.evaluation = evaluation
        self.start = start
        _monthDate = State(initialValue: Clock.today.startDate(calendar: .current))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Palette.ink.color)
                Spacer()
                Button {
                    shift(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 44, height: 32)
                }
                .disabled(!canGoBack)
                .accessibilityLabel("Previous month")
                Button {
                    shift(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 44, height: 32)
                }
                .disabled(!canGoForward)
                .accessibilityLabel("Next month")
            }
            .foregroundStyle(Palette.gold.color)

            let labels = weekdayLabels
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 8) {
                ForEach(Array(labels.enumerated()), id: \.offset) { _, label in
                    Text(label)
                        .font(.caption2)
                        .foregroundStyle(Palette.muted.color)
                        .frame(maxWidth: .infinity)
                }
                ForEach(0..<leadingBlanks, id: \.self) { _ in
                    Color.clear.frame(height: 32)
                }
                ForEach(1...dayCount, id: \.self) { day in
                    dayCell(day)
                }
            }
        }
    }

    private var calendar: Calendar { .current }

    private var title: String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        return formatter.string(from: monthDate)
    }

    private var dayCount: Int {
        calendar.range(of: .day, in: .month, for: monthDate)?.count ?? 30
    }

    private var leadingBlanks: Int {
        guard let startOfMonth = calendar.dateInterval(of: .month, for: monthDate)?.start else { return 0 }
        let weekday = calendar.component(.weekday, from: startOfMonth)
        return (weekday - calendar.firstWeekday + 7) % 7
    }

    private var weekdayLabels: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let shift = max(0, calendar.firstWeekday - 1)
        guard symbols.count == 7 else { return symbols }
        return Array(symbols[shift...] + symbols[..<shift])
    }

    private var canGoBack: Bool {
        let startMonth = Calendar.current.date(from: DateComponents(year: start.year, month: start.month, day: 1)) ?? monthDate
        return calendar.compare(monthDate, to: startMonth, toGranularity: .month) == .orderedDescending
    }

    private var canGoForward: Bool {
        calendar.compare(monthDate, to: Clock.now, toGranularity: .month) == .orderedAscending
    }

    private func shift(by months: Int) {
        guard let next = calendar.date(byAdding: .month, value: months, to: monthDate) else { return }
        monthDate = next
    }

    private func dayCell(_ dayNumber: Int) -> some View {
        let parts = calendar.dateComponents([.year, .month], from: monthDate)
        let stamp = DayStamp(year: parts.year ?? 1, month: parts.month ?? 1, day: dayNumber)
        let status = evaluation.days[stamp]
        let isToday = stamp == Clock.today
        return VStack(spacing: 4) {
            Text("\(dayNumber)")
                .font(.caption.weight(isToday ? .semibold : .regular))
                .foregroundStyle(isToday ? Palette.gold.color : Palette.ink.color.opacity(status == nil ? 0.35 : 0.9))
            Circle()
                .fill(fill(status))
                .overlay(Circle().stroke(stroke(status), lineWidth: 1))
                .frame(width: 7, height: 7)
        }
        .frame(maxWidth: .infinity, minHeight: 32)
        .accessibilityLabel(accessibility(day: stamp, status: status))
    }

    private func fill(_ status: ResolvedDay?) -> Color {
        switch status {
        case .completed, .clean:
            return Palette.gold.color
        case .slip:
            return Palette.slip.color
        case .protectedSlip:
            return Palette.amber.color
        default:
            return .clear
        }
    }

    private func stroke(_ status: ResolvedDay?) -> Color {
        switch status {
        case .frozen:
            return Palette.gold.color
        case .pending:
            return Color.white.opacity(0.45)
        case .missed:
            return Color.white.opacity(0.18)
        default:
            return .clear
        }
    }

    private func accessibility(day: DayStamp, status: ResolvedDay?) -> String {
        let name: String
        switch status {
        case .completed: name = "kept"
        case .clean: name = "clean"
        case .frozen: name = "protected by a freeze"
        case .protectedSlip: name = "slip, streak protected"
        case .slip: name = "slip"
        case .missed: name = "missed"
        case .pending: name = "still open"
        case nil: name = "outside this habit"
        }
        return "\(day.key), \(name)"
    }
}
