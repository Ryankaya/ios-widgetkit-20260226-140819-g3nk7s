import Foundation

struct PomodoroTask: Identifiable, Equatable {
    let id: UUID
    var title: String
    var isCompleted: Bool
    var completedPomodoros: Int

    init(id: UUID = UUID(), title: String, isCompleted: Bool = false, completedPomodoros: Int = 0) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.completedPomodoros = completedPomodoros
    }
}

struct PomodoroProject: Identifiable, Equatable {
    let id: UUID
    var name: String
    var tasks: [PomodoroTask]

    init(id: UUID = UUID(), name: String, tasks: [PomodoroTask] = []) {
        self.id = id
        self.name = name
        self.tasks = tasks
    }
}

enum PomodoroPhase: CaseIterable {
    case focus
    case shortBreak
    case longBreak

    var title: String {
        switch self {
        case .focus:
            return "Focus"
        case .shortBreak:
            return "Short Break"
        case .longBreak:
            return "Long Break"
        }
    }

    var duration: Int {
        switch self {
        case .focus:
            return 25 * 60
        case .shortBreak:
            return 5 * 60
        case .longBreak:
            return 15 * 60
        }
    }
}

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

    private var completedFocusSessions = 0
    private var timerTask: Task<Void, Never>?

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
            startTimer()
        }
    }

    func resetCurrentPhase() {
        stopTimer()
        remainingSeconds = phase.duration
    }

    func skipToNextPhase() {
        stopTimer()
        advancePhase()
    }

    func selectProject(_ id: UUID) {
        selectedProjectID = id
        activeTaskID = nil
    }

    func addProject() {
        let trimmed = projectDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let newProject = PomodoroProject(name: trimmed)
        projects.append(newProject)
        selectedProjectID = newProject.id
        projectDraft = ""
    }

    func addTask() {
        let trimmed = taskDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        updateSelectedProject { project in
            project.tasks.append(PomodoroTask(title: trimmed))
        }
        taskDraft = ""
    }

    func deleteTasks(at offsets: IndexSet) {
        updateSelectedProject { project in
            project.tasks.remove(atOffsets: offsets)
        }
        if let activeTaskID,
           !selectedProjectTasks.contains(where: { $0.id == activeTaskID }) {
            self.activeTaskID = nil
        }
    }

    func toggleTask(_ id: UUID) {
        updateSelectedProject { project in
            guard let index = project.tasks.firstIndex(where: { $0.id == id }) else { return }
            project.tasks[index].isCompleted.toggle()
        }
    }

    func setActiveTask(_ id: UUID) {
        activeTaskID = id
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
        timerTask?.cancel()
        timerTask = nil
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
            completedFocusSessions += 1
            incrementActiveTaskPomodoros()
        }

        advancePhase()
    }

    private func advancePhase() {
        switch phase {
        case .focus:
            if completedFocusSessions % 4 == 0 {
                phase = .longBreak
            } else {
                phase = .shortBreak
            }
        case .shortBreak, .longBreak:
            phase = .focus
        }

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
}
