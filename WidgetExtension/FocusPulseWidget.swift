import SwiftUI
import WidgetKit

struct FocusPulseEntry: TimelineEntry {
    let date: Date
    let prompt: String
}

struct FocusPulseProvider: TimelineProvider {
    private static let prompts = [
        "Single-task for 25 minutes",
        "Silence notifications now",
        "Take a short stretch break",
        "Capture your next top task",
        "Review one finished task"
    ]

    func placeholder(in context: Context) -> FocusPulseEntry {
        FocusPulseEntry(date: Date(), prompt: Self.prompts[0])
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusPulseEntry) -> Void) {
        completion(FocusPulseEntry(date: Date(), prompt: Self.prompts[1]))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusPulseEntry>) -> Void) {
        let now = Date()
        let entries: [FocusPulseEntry] = (0..<5).compactMap { index in
            guard let date = Calendar.current.date(byAdding: .hour, value: index, to: now) else {
                return nil
            }
            return FocusPulseEntry(date: date, prompt: Self.prompts[index % Self.prompts.count])
        }

        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct FocusPulseWidgetView: View {
    var entry: FocusPulseProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Focus Pulse")
                .font(.headline)
            Text(entry.prompt)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(3)
            Spacer()
            Text(entry.date, style: .time)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.tertiary)
        }
        .padding()
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [.indigo.opacity(0.2), .mint.opacity(0.2)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

struct FocusPulseWidget: Widget {
    let kind: String = "FocusPulseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FocusPulseProvider()) { entry in
            FocusPulseWidgetView(entry: entry)
        }
        .configurationDisplayName("Focus Pulse")
        .description("Cycles focus prompts each hour using WidgetKit timelines.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct FocusPulseWidgetBundle: WidgetBundle {
    var body: some Widget {
        FocusPulseWidget()
    }
}
