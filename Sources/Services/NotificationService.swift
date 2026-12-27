import Foundation
import UserNotifications

@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()
    private let completionIdentifier = "com.pomodorofocus.session.complete"

    private init() {}

    func requestAuthorizationIfNeeded() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func scheduleCompletion(for mode: PomodoroMode, after seconds: TimeInterval, taskTitle: String?) {
        cancelPending()
        guard seconds >= 1 else { return }

        let content = UNMutableNotificationContent()
        switch mode {
        case .focus:
            content.title = "专注完成"
            if let taskTitle, !taskTitle.isEmpty {
                content.body = "「\(taskTitle)」完成了一个番茄，休息一下吧。"
            } else {
                content.body = "本轮专注已结束，起来放松眼睛吧。"
            }
        case .shortBreak:
            content.title = "短休息结束"
            content.body = "准备好进入下一轮专注了吗？"
        case .longBreak:
            content.title = "长休息结束"
            content.body = "精力已恢复，开启新一轮番茄吧。"
        }
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(
            identifier: completionIdentifier,
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    func cancelPending() {
        center.removePendingNotificationRequests(withIdentifiers: [completionIdentifier])
    }
}
