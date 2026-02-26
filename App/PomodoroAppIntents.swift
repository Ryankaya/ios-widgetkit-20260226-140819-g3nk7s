import AppIntents

struct OpenFocusPulseIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Focus Pulse"
    static var description = IntentDescription("Open the Focus Pulse Pomodoro app.")
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}

struct FocusPulseShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenFocusPulseIntent(),
            phrases: [
                "Open Focus Pulse in \(.applicationName)",
                "Start planning in \(.applicationName)"
            ],
            shortTitle: "Open Focus Pulse",
            systemImageName: "timer"
        )
    }
}
