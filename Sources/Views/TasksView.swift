import SwiftUI

struct TasksView: View {
    @Bindable var store: PomodoroStore
    @State private var draftTitle: String = ""
    @State private var draftEstimate: Int = 2
    @FocusState private var isInputFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                Text("专注任务")
                    .font(.headline)
                Spacer()
                if store.tasks.contains(where: { $0.isCompleted }) {
                    Button("清除已完成") {
                        store.clearCompletedTasks()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(store.mode.accentColor)
                }
            }

            // Add Task Bar
            HStack(spacing: 8) {
                TextField("写下这次要专注的事…", text: $draftTitle)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .background(Color(.secondarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .focused($isInputFocused)
                    .submitLabel(.done)
                    .onSubmit(submitNewTask)

                Menu {
                    ForEach([1, 2, 3, 4, 6, 8], id: \.self) { count in
                        Button("\(count) 个番茄") {
                            draftEstimate = count
                        }
                    }
                } label: {
                    Text("\(draftEstimate) 🍅")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 58, height: 42)
                        .background(Color(.secondarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                Button(action: submitNewTask) {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(store.mode.accentColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
            }

            // Task Rows
            if store.tasks.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "checklist")
                        .font(.title2)
                        .foregroundStyle(.tertiary)
                    Text("添加一个小目标，让每个番茄更有方向")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(store.tasks) { task in
                        let isSelected = task.id == store.selectedTaskID && !task.isCompleted
                        HStack(spacing: 10) {
                            Button {
                                store.toggleTaskCompletion(task.id)
                            } label: {
                                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 22))
                                    .foregroundStyle(task.isCompleted ? store.mode.accentColor : Color.secondary.opacity(0.6))
                            }
                            .buttonStyle(.plain)

                            Text(task.title)
                                .font(.body)
                                .strikethrough(task.isCompleted, color: Color.secondary)
                                .foregroundStyle(task.isCompleted ? Color.secondary : Color.primary)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Text("\(task.completedPomodoros)/\(task.estimatedPomodoros) 🍅")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(isSelected ? store.mode.accentColor : Color.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    isSelected ? Color(.systemBackground) : Color(.secondarySystemFill),
                                    in: Capsule()
                                )

                            Button {
                                store.deleteTask(task.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.tertiary)
                                    .frame(width: 28, height: 28)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            isSelected ? store.mode.accentColor.opacity(0.13) : Color(.secondarySystemFill).opacity(0.35),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .onTapGesture {
                            if !task.isCompleted {
                                store.selectTask(task.id)
                            }
                        }
                    }
                }
            }
        }
    }

    private func submitNewTask() {
        guard !draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        store.addTask(title: draftTitle, estimate: draftEstimate)
        draftTitle = ""
        isInputFocused = false
    }
}
