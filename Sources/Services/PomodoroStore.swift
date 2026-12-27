import Foundation
import Observation
import SwiftUI
import UIKit

@MainActor
@Observable
final class PomodoroStore {
    var settings: PomodoroSettings = PomodoroSettings()
    var mode: PomodoroMode = .focus
    var isRunning: Bool = false
    var endDate: Date?
    var totalSeconds: TimeInterval = 25 * 60
    var remainingSeconds: TimeInterval = 25 * 60
    var cycleCount: Int = 0
    var tasks: [FocusTask] = []
    var selectedTaskID: UUID?
    var history: [String: DailyFocusStat] = [:]
    var ambientSound: AmbientSound = .off
    var toastMessage: String?
    var isDeskMode: Bool = false

    private let storageKey = "com.pomodorofocus.state.v1"
    private var tickTimer: Timer?
    private var toastTask: Task<Void, Never>?

    init() {
        load()
        if tasks.isEmpty {
            let starter = FocusTask(title: "完成今日核心专注任务", estimatedPomodoros: 2)
            tasks = [starter]
            selectedTaskID = starter.id
        }
        reconcileTimerOnForeground()
        if isRunning {
            startTicker()
        }
        syncIdleTimer()
    }

    // MARK: - Computed Properties

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return max(0, min(1, remainingSeconds / totalSeconds))
    }

    var formattedTime: String {
        let secs = Int(ceil(max(0, remainingSeconds)))
        let m = secs / 60
        let s = secs % 60
        return String(format: "%02d:%02d", m, s)
    }

    var isPristine: Bool {
        abs(remainingSeconds - totalSeconds) < 0.9
    }

    var primaryButtonTitle: String {
        if isRunning { return "暂停" }
        if isPristine {
            return mode == .focus ? "开始专注" : "开始休息"
        }
        return "继续"
    }

    var formattedEndClock: String? {
        guard isRunning, let endDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return "预计 \(formatter.string(from: endDate)) 结束"
    }

    var activeTask: FocusTask? {
        guard let id = selectedTaskID else { return nil }
        return tasks.first(where: { $0.id == id && !$0.isCompleted })
    }

    var todayStat: DailyFocusStat {
        history[Self.dateKey(for: Date())] ?? DailyFocusStat()
    }

    var currentStreak: Int {
        var streak = 0
        let cal = Calendar.current
        var date = Date()
        if (history[Self.dateKey(for: date)]?.pomodoroCount ?? 0) == 0 {
            date = cal.date(byAdding: .day, value: -1, to: date) ?? date
        }
        for _ in 0..<365 {
            let key = Self.dateKey(for: date)
            if (history[key]?.pomodoroCount ?? 0) > 0 {
                streak += 1
                date = cal.date(byAdding: .day, value: -1, to: date) ?? date
            } else {
                break
            }
        }
        return streak
    }

    var lastSevenDays: [DayChartItem] {
        let cal = Calendar.current
        let weekdaySymbols = ["日", "一", "二", "三", "四", "五", "六"]
        var items: [DayChartItem] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            let date = cal.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            let key = Self.dateKey(for: date)
            let count = history[key]?.pomodoroCount ?? 0
            let wd = cal.component(.weekday, from: date) - 1
            let label = offset == 0 ? "今" : weekdaySymbols[max(0, min(6, wd))]
            items.append(DayChartItem(id: key, label: label, count: count, isToday: offset == 0))
        }
        return items
    }

    // MARK: - Timer Controls

    func toggleTimer() {
        if isRunning {
            pauseTimer()
        } else {
            startTimer()
        }
    }

    func startTimer() {
        if remainingSeconds <= 0.5 {
            totalSeconds = settings.durationSeconds(for: mode)
            remainingSeconds = totalSeconds
        }
        isRunning = true
        endDate = Date().addingTimeInterval(remainingSeconds)
        triggerImpact(.medium)

        Task {
            await NotificationService.shared.requestAuthorizationIfNeeded()
        }
        NotificationService.shared.scheduleCompletion(
            for: mode,
            after: remainingSeconds,
            taskTitle: activeTask?.title
        )

        AudioService.shared.updateTimerRunning(true)
        syncIdleTimer()
        startTicker()
        save()
    }

    func pauseTimer() {
        guard isRunning else { return }
        if let endDate {
            remainingSeconds = max(0, endDate.timeIntervalSinceNow)
        }
        isRunning = false
        endDate = nil
        stopTicker()
        NotificationService.shared.cancelPending()
        AudioService.shared.updateTimerRunning(false)
        syncIdleTimer()
        triggerImpact(.light)
        save()
    }

    func resetTimer() {
        pauseTimer()
        totalSeconds = settings.durationSeconds(for: mode)
        remainingSeconds = totalSeconds
        showToast("计时器已重置")
        save()
    }

    func switchMode(_ newMode: PomodoroMode) {
        guard newMode != mode else { return }
        pauseTimer()
        mode = newMode
        totalSeconds = settings.durationSeconds(for: newMode)
        remainingSeconds = totalSeconds
        triggerImpact(.light)
        save()
    }

    func addFiveMinutes() {
        let extra: TimeInterval = 5 * 60
        totalSeconds += extra
        remainingSeconds += extra
        if isRunning, let currentEnd = endDate {
            endDate = currentEnd.addingTimeInterval(extra)
            NotificationService.shared.scheduleCompletion(
                for: mode,
                after: remainingSeconds,
                taskTitle: activeTask?.title
            )
        }
        triggerImpact(.light)
        showToast("已延长 5 分钟")
        save()
    }

    func skipCurrentPhase() {
        completeCurrentPhase(skipped: true)
        showToast("已切换至下一阶段")
    }

    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .active:
            reconcileTimerOnForeground()
            syncIdleTimer()
        case .background:
            save()
        default:
            break
        }
    }

    private func reconcileTimerOnForeground() {
        guard isRunning, let endDate else { return }
        let left = endDate.timeIntervalSinceNow
        if left <= 0 {
            completeCurrentPhase(skipped: false)
        } else {
            remainingSeconds = left
            startTicker()
        }
    }

    private func startTicker() {
        stopTicker()
        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        tickTimer = timer
    }

    private func stopTicker() {
        tickTimer?.invalidate()
        tickTimer = nil
    }

    private func tick() {
        guard isRunning, let endDate else { return }
        let left = endDate.timeIntervalSinceNow
        if left <= 0 {
            remainingSeconds = 0
            completeCurrentPhase(skipped: false)
        } else {
            remainingSeconds = left
        }
    }

    private func completeCurrentPhase(skipped: Bool) {
        stopTicker()
        isRunning = false
        endDate = nil
        NotificationService.shared.cancelPending()
        AudioService.shared.updateTimerRunning(false)
        syncIdleTimer()

        if !skipped {
            AudioService.shared.playChime(settings.chimeSound)
            triggerNotificationHaptic(.success)
        }

        let finishedMode = mode

        if finishedMode == .focus {
            if !skipped {
                let mins = max(1, Int(round(totalSeconds / 60)))
                recordCompletedPomodoro(minutes: mins)
                cycleCount += 1
            }
            let isLong = cycleCount > 0 && cycleCount % max(2, settings.longBreakInterval) == 0
            let nextMode: PomodoroMode = isLong ? .longBreak : .shortBreak
            mode = nextMode
            totalSeconds = settings.durationSeconds(for: nextMode)
            remainingSeconds = totalSeconds

            if !skipped {
                showToast(isLong ? "完成一整轮专注！享受长休息吧" : "专注完成！起来活动一下吧")
                if settings.autoStartBreak {
                    scheduleAutoStart()
                }
            }
        } else {
            mode = .focus
            totalSeconds = settings.durationSeconds(for: .focus)
            remainingSeconds = totalSeconds
            if !skipped {
                showToast("休息结束，准备开始下一轮专注")
                if settings.autoStartFocus {
                    scheduleAutoStart()
                }
            }
        }

        save()
    }

    private func scheduleAutoStart() {
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            if !isRunning {
                startTimer()
            }
        }
    }

    private func recordCompletedPomodoro(minutes: Int) {
        let key = Self.dateKey(for: Date())
        var stat = history[key] ?? DailyFocusStat()
        stat.pomodoroCount += 1
        stat.focusMinutes += minutes
        history[key] = stat

        if let id = selectedTaskID, let idx = tasks.firstIndex(where: { $0.id == id }) {
            tasks[idx].completedPomodoros += 1
        }
    }

    // MARK: - Ambient Audio

    func selectAmbient(_ sound: AmbientSound) {
        ambientSound = sound
        AudioService.shared.setAmbient(sound, volume: settings.ambientVolume, isTimerRunning: isRunning)
        triggerImpact(.light)
    }

    func updateAmbientVolume(_ volume: Double) {
        settings.ambientVolume = volume
        AudioService.shared.updateVolume(volume)
        save()
    }

    // MARK: - Tasks

    func addTask(title: String, estimate: Int) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let task = FocusTask(title: trimmed, estimatedPomodoros: max(1, min(12, estimate)))
        tasks.insert(task, at: 0)
        selectedTaskID = task.id
        triggerImpact(.light)
        save()
    }

    func toggleTaskCompletion(_ id: UUID) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[idx].isCompleted.toggle()
        if tasks[idx].isCompleted && selectedTaskID == id {
            selectedTaskID = tasks.first(where: { !$0.isCompleted })?.id
        }
        triggerImpact(.light)
        save()
    }

    func selectTask(_ id: UUID) {
        guard let task = tasks.first(where: { $0.id == id }), !task.isCompleted else { return }
        selectedTaskID = id
        triggerImpact(.light)
        save()
    }

    func deleteTask(_ id: UUID) {
        tasks.removeAll(where: { $0.id == id })
        if selectedTaskID == id {
            selectedTaskID = tasks.first(where: { !$0.isCompleted })?.id
        }
        save()
    }

    func clearCompletedTasks() {
        let before = tasks.count
        tasks.removeAll(where: { $0.isCompleted })
        if tasks.count < before {
            showToast("已清除已完成任务")
            save()
        }
    }

    // MARK: - Settings

    func applyPreset(focus: Int, shortBreak: Int, longBreak: Int) {
        settings.focusMinutes = focus
        settings.shortBreakMinutes = shortBreak
        settings.longBreakMinutes = longBreak
        refreshDurationIfIdle()
        save()
    }

    func refreshDurationIfIdle() {
        if !isRunning {
            totalSeconds = settings.durationSeconds(for: mode)
            remainingSeconds = totalSeconds
        }
        syncIdleTimer()
        save()
    }

    // MARK: - Helpers

    private func syncIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = isRunning && settings.keepScreenAwake
    }

    private func triggerImpact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard settings.hapticsEnabled else { return }
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }

    private func triggerNotificationHaptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard settings.hapticsEnabled else { return }
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(type)
    }

    func showToast(_ message: String) {
        toastMessage = message
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(for: .seconds(2.4))
            if !Task.isCancelled {
                toastMessage = nil
            }
        }
    }

    private func save() {
        let payload = PersistedPomodoroState(
            settings: settings,
            mode: mode,
            isRunning: isRunning,
            endDate: endDate,
            totalSeconds: totalSeconds,
            remainingSeconds: remainingSeconds,
            cycleCount: cycleCount,
            tasks: tasks,
            selectedTaskID: selectedTaskID,
            history: history
        )
        if let data = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode(PersistedPomodoroState.self, from: data) else {
            totalSeconds = settings.durationSeconds(for: mode)
            remainingSeconds = totalSeconds
            return
        }
        settings = saved.settings
        mode = saved.mode
        isRunning = saved.isRunning
        endDate = saved.endDate
        totalSeconds = max(60, saved.totalSeconds)
        remainingSeconds = max(0, saved.remainingSeconds)
        cycleCount = saved.cycleCount
        tasks = saved.tasks
        selectedTaskID = saved.selectedTaskID
        history = saved.history
    }

    static func dateKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
