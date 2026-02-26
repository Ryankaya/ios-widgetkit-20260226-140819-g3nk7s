import SwiftUI
import WidgetKit

struct FocusPulseEntry: TimelineEntry {
    let date: Date
    let phaseTitle: String
    let projectName: String
    let taskTitle: String
    let completedPomodoros: Int
    let isRunning: Bool
    let remainingSeconds: Int
    let sessionEndDate: Date?
}

struct FocusPulseProvider: TimelineProvider {
    private let appGroupID = "group.com.ryankaya.ioswidgetkit20260226140819g3nk7s"

    func placeholder(in context: Context) -> FocusPulseEntry {
        FocusPulseEntry(
            date: Date(),
            phaseTitle: "Focus",
            projectName: "Default Project",
            taskTitle: "Run one 25-minute focus sprint",
            completedPomodoros: 2,
            isRunning: true,
            remainingSeconds: 24 * 60 + 42,
            sessionEndDate: Date().addingTimeInterval(24 * 60 + 42)
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusPulseEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusPulseEntry>) -> Void) {
        let now = Date()
        let entry = loadEntry(referenceDate: now)

        let policy: TimelineReloadPolicy
        if entry.isRunning, let sessionEndDate = entry.sessionEndDate, sessionEndDate > now {
            policy = .after(sessionEndDate.addingTimeInterval(1))
        } else {
            policy = .after(now.addingTimeInterval(15 * 60))
        }

        completion(Timeline(entries: [entry], policy: policy))
    }

    private func loadEntry(referenceDate: Date = Date()) -> FocusPulseEntry {
        let defaults = UserDefaults(suiteName: appGroupID)

        let phaseRaw = defaults?.string(forKey: "pomodoro_phase") ?? "focus"
        let phaseTitle = phaseRaw == "shortBreak" ? "Short Break" : "Focus"
        let projectName = defaults?.string(forKey: "pomodoro_project_name") ?? "No Project"
        let taskTitle = defaults?.string(forKey: "pomodoro_task_title") ?? "No Active Task"
        let completedPomodoros = defaults?.integer(forKey: "pomodoro_task_pomodoros") ?? 0
        let storedRemaining = defaults?.integer(forKey: "pomodoro_remaining_seconds") ?? 25 * 60
        let storedIsRunning = defaults?.bool(forKey: "pomodoro_is_running") ?? false
        let endTimestamp = defaults?.double(forKey: "pomodoro_session_end_timestamp") ?? 0

        let endDate = endTimestamp > 0 ? Date(timeIntervalSince1970: endTimestamp) : nil

        let effectiveRemaining: Int
        let effectiveRunning: Bool
        if storedIsRunning, let endDate {
            let seconds = max(0, Int(endDate.timeIntervalSince(referenceDate).rounded()))
            effectiveRemaining = seconds
            effectiveRunning = seconds > 0
        } else {
            effectiveRemaining = max(0, storedRemaining)
            effectiveRunning = false
        }

        return FocusPulseEntry(
            date: referenceDate,
            phaseTitle: phaseTitle,
            projectName: projectName,
            taskTitle: taskTitle,
            completedPomodoros: completedPomodoros,
            isRunning: effectiveRunning,
            remainingSeconds: effectiveRemaining,
            sessionEndDate: effectiveRunning ? endDate : nil
        )
    }
}

struct FocusPulseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: FocusPulseProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(entry.phaseTitle)
                .font(.headline.weight(.semibold))
                .foregroundStyle(entry.phaseTitle == "Focus" ? .indigo : .teal)

            if entry.isRunning, let sessionEndDate = entry.sessionEndDate {
                Text(sessionEndDate, style: .timer)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .monospacedDigit()
            } else {
                Text(formatDuration(entry.remainingSeconds))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }

            Text(entry.taskTitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(family == .systemSmall ? 2 : 3)

            if family == .systemMedium {
                Text(entry.projectName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            HStack {
                Text("Pomos: \(entry.completedPomodoros)")
                Spacer()
                Text(entry.isRunning ? "Running" : "Paused")
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.tertiary)
        }
        .padding()
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [.indigo.opacity(0.22), .mint.opacity(0.22)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let safeSeconds = max(0, seconds)
        let minutes = safeSeconds / 60
        let remainingSeconds = safeSeconds % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }
}

struct FocusPulseWidget: Widget {
    let kind: String = "FocusPulseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FocusPulseProvider()) { entry in
            FocusPulseWidgetView(entry: entry)
        }
        .configurationDisplayName("Focus Pulse")
        .description("Shows active task and Pomodoro timer from the Focus Pulse app.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct FocusPulseWidgetBundle: WidgetBundle {
    var body: some Widget {
        FocusPulseWidget()
    }
}
