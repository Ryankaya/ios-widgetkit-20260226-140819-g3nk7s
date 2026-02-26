import Foundation

enum PomodoroPhase: String, Codable {
    case focus
    case shortBreak

    var title: String {
        switch self {
        case .focus:
            return "Focus"
        case .shortBreak:
            return "Short Break"
        }
    }

    var duration: Int {
        switch self {
        case .focus:
            return 25 * 60
        case .shortBreak:
            return 5 * 60
        }
    }

    var next: PomodoroPhase {
        switch self {
        case .focus:
            return .shortBreak
        case .shortBreak:
            return .focus
        }
    }
}

struct PomodoroTask: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var isCompleted: Bool
    var completedPomodoros: Int

    init(
        id: UUID = UUID(),
        title: String,
        isCompleted: Bool = false,
        completedPomodoros: Int = 0
    ) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.completedPomodoros = completedPomodoros
    }
}

struct PomodoroProject: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var tasks: [PomodoroTask]

    init(id: UUID = UUID(), name: String, tasks: [PomodoroTask] = []) {
        self.id = id
        self.name = name
        self.tasks = tasks
    }
}

struct PersistedPomodoroState: Codable {
    var projects: [PomodoroProject]
    var selectedProjectID: UUID?
    var activeTaskID: UUID?
}
