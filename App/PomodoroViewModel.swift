import Foundation
import SwiftUI
import WidgetKit

@MainActor
final class PomodoroViewModel: ObservableObject {
    @Published var phase: PomodoroPhase = .focus
    @Published var remainingSeconds: Int = PomodoroPhase.focus.duration
    @Published var isRunning = false

    @Published var projects: [PomodoroProject] = []
    @Published var selectedProjectID: UUID?
    @Published var taskDraft = ""
    @Published var projectDraft = ""
    @Published var activeTaskID: UUID?

    private var timerTask: Task<Void, Never>?
    private var sessionEndDate: Date?

    private let appStateKey = "pomodoro_state_v1"
    private let appGroupID = "group.com.ryankaya.ioswidgetkit20260226140819g3nk7s"
    private let widgetKind = "FocusPulseWidget"

    private enum SharedKeys {
        static let phase = "pomodoro_phase"
        static let isRunning = "pomodoro_is_running"
        static let remainingSeconds = "pomodoro_remaining_seconds"
        static let sessionEndTimestamp = "pomodoro_session_end_timestamp"
        static let projectName = "pomodoro_project_name"
        static let taskTitle = "pomodoro_task_title"
        static let taskPomodoros = "pomodoro_task_pomodoros"
    }

    init() {
        loadState()
        ensureSeedData()
        syncWidgetSnapshot(reload: true)
    }

    deinit {
        timerTask?.cancel()
    }

    var timerText: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    var selectedProjectTasks: [PomodoroTask] {
        guard let selectedProjectID,
              let project = projects.first(where: { $0.id == selectedProjectID }) else {
            return []
        }
        return project.tasks
    }

    var activeTask: PomodoroTask? {
        guard let activeTaskID else { return nil }
        return selectedProjectTasks.first(where: { $0.id == activeTaskID })
    }

    func startOrPauseTimer() {
        if isRunning {
            stopTimer()
        } else {
            isRunning = true
            sessionEndDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
            syncWidgetSnapshot(reload: true)
            startTimer()
        }
    }

    func resetCurrentPhase() {
        stopTimer()
        remainingSeconds = phase.duration
        saveState()
        syncWidgetSnapshot(reload: true)
    }

    func skipToNextPhase() {
        stopTimer()
        advancePhase()
        saveState()
        syncWidgetSnapshot(reload: true)
    }

    func selectProject(_ id: UUID) {
        selectedProjectID = id
        activeTaskID = nil
        saveState()
        syncWidgetSnapshot(reload: true)
    }

    func addProject() {
        let trimmed = projectDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let newProject = PomodoroProject(name: trimmed)
        projects.append(newProject)
        selectedProjectID = newProject.id
        projectDraft = ""
        saveState()
        syncWidgetSnapshot(reload: true)
    }

    func addTask() {
        let trimmed = taskDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        updateSelectedProject { project in
            project.tasks.append(PomodoroTask(title: trimmed))
        }
        taskDraft = ""
        saveState()
        syncWidgetSnapshot(reload: true)
    }

    func deleteTasks(at offsets: IndexSet) {
        updateSelectedProject { project in
            project.tasks.remove(atOffsets: offsets)
        }
        if let activeTaskID,
           !selectedProjectTasks.contains(where: { $0.id == activeTaskID }) {
            self.activeTaskID = nil
        }
        saveState()
        syncWidgetSnapshot(reload: true)
    }

    func toggleTask(_ id: UUID) {
        updateSelectedProject { project in
            guard let index = project.tasks.firstIndex(where: { $0.id == id }) else { return }
            project.tasks[index].isCompleted.toggle()
        }
        saveState()
        syncWidgetSnapshot(reload: true)
    }

    func setActiveTask(_ id: UUID) {
        activeTaskID = id
        saveState()
        syncWidgetSnapshot(reload: true)
    }

    private func startTimer() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while let self, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                await MainActor.run {
                    self.tick()
                }
            }
        }
    }

    private func stopTimer() {
        isRunning = false
        sessionEndDate = nil
        timerTask?.cancel()
        timerTask = nil
        syncWidgetSnapshot(reload: true)
    }

    private func tick() {
        guard remainingSeconds > 0 else { return }
        remainingSeconds -= 1

        if remainingSeconds == 0 {
            handlePhaseCompletion()
        }
    }

    private func handlePhaseCompletion() {
        stopTimer()
        if phase == .focus {
            incrementActiveTaskPomodoros()
        }
        advancePhase()
        saveState()
        syncWidgetSnapshot(reload: true)
    }

    private func advancePhase() {
        phase = phase.next
        remainingSeconds = phase.duration
    }

    private func incrementActiveTaskPomodoros() {
        guard let activeTaskID else { return }
        updateSelectedProject { project in
            guard let index = project.tasks.firstIndex(where: { $0.id == activeTaskID }) else { return }
            project.tasks[index].completedPomodoros += 1
        }
    }

    private func updateSelectedProject(_ update: (inout PomodoroProject) -> Void) {
        guard let selectedProjectID,
              let index = projects.firstIndex(where: { $0.id == selectedProjectID }) else {
            return
        }
        update(&projects[index])
    }

    private func ensureSeedData() {
        if projects.isEmpty {
            projects = [
                PomodoroProject(
                    name: "Default Project",
                    tasks: [
                        PomodoroTask(title: "Plan top 3 tasks"),
                        PomodoroTask(title: "Run one 25-minute focus sprint")
                    ]
                )
            ]
        }

        if selectedProjectID == nil || projects.contains(where: { $0.id == selectedProjectID }) == false {
            selectedProjectID = projects.first?.id
        }

        if activeTaskID == nil || selectedProjectTasks.contains(where: { $0.id == activeTaskID }) == false {
            activeTaskID = selectedProjectTasks.first?.id
        }

        saveState()
    }

    private func saveState() {
        let persisted = PersistedPomodoroState(
            projects: projects,
            selectedProjectID: selectedProjectID,
            activeTaskID: activeTaskID
        )
        guard let data = try? JSONEncoder().encode(persisted) else { return }
        UserDefaults.standard.set(data, forKey: appStateKey)
    }

    private func loadState() {
        guard
            let data = UserDefaults.standard.data(forKey: appStateKey),
            let persisted = try? JSONDecoder().decode(PersistedPomodoroState.self, from: data)
        else {
            return
        }

        projects = persisted.projects
        selectedProjectID = persisted.selectedProjectID
        activeTaskID = persisted.activeTaskID
    }

    private func syncWidgetSnapshot(reload: Bool) {
        guard let sharedDefaults = UserDefaults(suiteName: appGroupID) else { return }

        sharedDefaults.set(phase.rawValue, forKey: SharedKeys.phase)
        sharedDefaults.set(isRunning, forKey: SharedKeys.isRunning)
        sharedDefaults.set(remainingSeconds, forKey: SharedKeys.remainingSeconds)
        sharedDefaults.set(sessionEndDate?.timeIntervalSince1970 ?? 0, forKey: SharedKeys.sessionEndTimestamp)
        sharedDefaults.set(selectedProject?.name ?? "No Project", forKey: SharedKeys.projectName)
        sharedDefaults.set(activeTask?.title ?? "No Active Task", forKey: SharedKeys.taskTitle)
        sharedDefaults.set(activeTask?.completedPomodoros ?? 0, forKey: SharedKeys.taskPomodoros)

        if reload {
            WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
        }
    }

    private var selectedProject: PomodoroProject? {
        guard let selectedProjectID else { return nil }
        return projects.first(where: { $0.id == selectedProjectID })
    }
}
