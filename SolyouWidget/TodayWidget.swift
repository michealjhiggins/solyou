import SolyouCore
import SwiftUI
import WidgetKit

struct TodayEntry: TimelineEntry {
    var date: Date
    var snapshot: WidgetSnapshot
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: .now, snapshot: TodayWidgetGallery.snapshot)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        if context.isPreview {
            completion(TodayEntry(date: .now, snapshot: TodayWidgetGallery.snapshot))
            return
        }
        load(completion: completion)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        Task { @MainActor in
            let entry = TodayEntry(date: .now, snapshot: SharedStore.widgetSnapshot())
            let next = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now.addingTimeInterval(1800)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    private func load(completion: @escaping (TodayEntry) -> Void) {
        Task { @MainActor in
            completion(TodayEntry(date: .now, snapshot: SharedStore.widgetSnapshot()))
        }
    }
}

enum TodayWidgetGallery {
    static let snapshot = WidgetSnapshot(
        lines: [
            WidgetHabitLine(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID(), name: "Read", emoji: "📚", kind: .build, streak: 12, settled: false),
            WidgetHabitLine(id: UUID(uuidString: "00000000-0000-0000-0000-000000000002") ?? UUID(), name: "Stillness", emoji: "🍃", kind: .quit, streak: 30, settled: true),
        ],
        sun: SunPresence(score: 0.86, scale: 1.14, glow: 0.9, line: "The sun is bright"),
        groupReady: true
    )
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SolyouToday", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color.black
                }
        }
        .configurationDisplayName("Today")
        .description("Today's habits and streaks.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct TodayWidgetView: View {
    var entry: TodayEntry
    @Environment(\.widgetFamily) private var family

    private var lines: [WidgetHabitLine] {
        let limit: Int
        switch family {
        case .systemLarge: limit = 8
        case .systemMedium: limit = 4
        default: limit = 2
        }
        return Array(entry.snapshot.lines.prefix(limit))
    }

    var body: some View {
        ZStack {
            StarfieldView(animated: false)
            if !entry.snapshot.groupReady {
                unavailable
            } else if entry.snapshot.lines.isEmpty {
                empty
            } else {
                content
            }
        }
        .widgetURL(URL(string: "\(Brand.urlScheme)://today"))
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            ForEach(lines) { line in
                if let url = URL(string: "\(Brand.urlScheme)://habit/\(line.id.uuidString)") {
                    Link(destination: url) {
                        row(line)
                    }
                } else {
                    row(line)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(Brand.displayName)
                .font(.caption.weight(.semibold))
                .tracking(1.2)
                .foregroundStyle(Palette.gold.color)
            Spacer()
            Text(entry.snapshot.sun.line)
                .font(.caption2)
                .foregroundStyle(Palette.muted.color)
                .lineLimit(1)
        }
    }

    private func row(_ line: WidgetHabitLine) -> some View {
        HStack(spacing: 8) {
            Text(line.emoji)
            VStack(alignment: .leading, spacing: 1) {
                Text(line.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Palette.ink.color)
                    .lineLimit(1)
                Text(HabitSummary.streakText(kind: line.kind, days: line.streak))
                    .font(.caption2)
                    .foregroundStyle(Palette.muted.color)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            if line.kind == .build {
                Image(systemName: line.settled ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(Palette.gold.color)
            }
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Brand.displayName)
                .font(.caption.weight(.semibold))
                .tracking(1.2)
                .foregroundStyle(Palette.gold.color)
            Text("Your universe is quiet.")
                .font(.subheadline)
                .foregroundStyle(Palette.ink.color)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var unavailable: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Brand.displayName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.gold.color)
            Text("Sign both targets into the App Group so today's habits can appear here.")
                .font(.caption)
                .foregroundStyle(Palette.muted.color)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
