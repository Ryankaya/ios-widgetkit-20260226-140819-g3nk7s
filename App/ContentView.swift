import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = PomodoroViewModel()
    @State private var isShowingAddProject = false

    var body: some View {
        NavigationStack {
            List {
                timerSection
                projectSection
                tasksSection
            }
            .navigationTitle("Focus Pulse")
            .sheet(isPresented: $isShowingAddProject) {
                addProjectSheet
            }
        }
    }

    private var timerSection: some View {
        Section("Pomodoro Timer") {
            VStack(spacing: 14) {
                Text(viewModel.phase.title)
                    .font(.headline)
                    .foregroundStyle(.secondary)

                Text(viewModel.timerText)
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)

                if let task = viewModel.activeTask {
                    Text("Active task: \(task.title)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                } else {
                    Text("Select a task to track completed focus sessions.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                HStack {
                    Button(viewModel.isRunning ? "Pause" : "Start") {
                        viewModel.startOrPauseTimer()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Reset") {
                        viewModel.resetCurrentPhase()
                    }
                    .buttonStyle(.bordered)

                    Button("Skip") {
                        viewModel.skipToNextPhase()
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private var projectSection: some View {
        Section("Project") {
            if viewModel.projects.isEmpty {
                Text("No projects yet.")
                    .foregroundStyle(.secondary)
            } else {
                Picker(
                    "Selected Project",
                    selection: Binding(
                        get: { viewModel.selectedProjectID ?? viewModel.projects.first?.id ?? UUID() },
                        set: { viewModel.selectProject($0) }
                    )
                ) {
                    ForEach(viewModel.projects) { project in
                        Text(project.name).tag(project.id)
                    }
                }
            }

            Button("Add Project") {
                isShowingAddProject = true
            }
        }
    }

    private var tasksSection: some View {
        Section("Tasks") {
            if viewModel.selectedProjectTasks.isEmpty {
                Text("Add a task and run a focus session.")
                    .foregroundStyle(.secondary)
            }

            ForEach(viewModel.selectedProjectTasks) { task in
                taskRow(task)
            }
            .onDelete(perform: viewModel.deleteTasks)

            HStack {
                TextField("New task", text: $viewModel.taskDraft)
                    .textInputAutocapitalization(.sentences)
                Button("Add") {
                    viewModel.addTask()
                }
                .disabled(
                    viewModel.selectedProjectID == nil ||
                    viewModel.taskDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
            }
        }
    }

    private func taskRow(_ task: PomodoroTask) -> some View {
        HStack(spacing: 12) {
            Button {
                viewModel.toggleTask(task.id)
            } label: {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .strikethrough(task.isCompleted, color: .secondary)
                Text("Pomodoros: \(task.completedPomodoros)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                viewModel.setActiveTask(task.id)
            } label: {
                if viewModel.activeTaskID == task.id {
                    Label("Active", systemImage: "timer")
                        .labelStyle(.titleAndIcon)
                        .font(.caption.bold())
                } else {
                    Text("Set Active")
                        .font(.caption)
                }
            }
            .buttonStyle(.bordered)
            .tint(viewModel.activeTaskID == task.id ? .indigo : .gray)
        }
    }

    private var addProjectSheet: some View {
        NavigationStack {
            Form {
                TextField("Project name", text: $viewModel.projectDraft)
                    .textInputAutocapitalization(.words)
            }
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.projectDraft = ""
                        isShowingAddProject = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        viewModel.addProject()
                        isShowingAddProject = false
                    }
                    .disabled(viewModel.projectDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
