import SwiftUI

enum PomodoroMode: String, CaseIterable, Identifiable, Codable {
    case focus
    case shortBreak
    case longBreak

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: return "专注"
        case .shortBreak: return "短休息"
        case .longBreak: return "长休息"
        }
    }

    var runningBadge: String {
        switch self {
        case .focus: return "专注中"
        case .shortBreak: return "短休息"
        case .longBreak: return "长休息"
        }
    }

    var idleHint: String {
        switch self {
        case .focus: return "点击开始进入心流"
        case .shortBreak: return "放松眼睛，深呼吸"
        case .longBreak: return "起身活动，充分恢复"
        }
    }

    var accentColor: Color {
        switch self {
        case .focus: return Color(.systemRed)
        case .shortBreak: return Color(.systemGreen)
        case .longBreak: return Color(.systemBlue)
        }
    }
}

enum ChimeSound: String, CaseIterable, Identifiable, Codable {
    case chime
    case marimba
    case bell
    case none

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chime: return "柔和风铃"
        case .marimba: return "清脆木琴"
        case .bell: return "极简铜钵"
        case .none: return "静音"
        }
    }
}

enum AmbientSound: String, CaseIterable, Identifiable, Codable {
    case off
    case rain
    case breeze
    case warm
    case tick

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "静音"
        case .rain: return "雨声"
        case .breeze: return "柔风"
        case .warm: return "暖噪"
        case .tick: return "滴答"
        }
    }

    var symbolName: String {
        switch self {
        case .off: return "speaker.slash.fill"
        case .rain: return "cloud.rain.fill"
        case .breeze: return "wind"
        case .warm: return "flame.fill"
        case .tick: return "metronome.fill"
        }
    }
}

enum AppAppearance: String, CaseIterable, Identifiable, Codable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色模式"
        case .dark: return "深色模式"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

struct PomodoroSettings: Codable, Equatable {
    var focusMinutes: Int = 25
    var shortBreakMinutes: Int = 5
    var longBreakMinutes: Int = 15
    var longBreakInterval: Int = 4
    var keepScreenAwake: Bool = true
    var autoStartBreak: Bool = false
    var autoStartFocus: Bool = false
    var hapticsEnabled: Bool = true
    var chimeSound: ChimeSound = .chime
    var appearance: AppAppearance = .system
    var ambientVolume: Double = 0.45

    func durationSeconds(for mode: PomodoroMode) -> TimeInterval {
        switch mode {
        case .focus: return TimeInterval(focusMinutes * 60)
        case .shortBreak: return TimeInterval(shortBreakMinutes * 60)
        case .longBreak: return TimeInterval(longBreakMinutes * 60)
        }
    }
}

struct FocusTask: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var estimatedPomodoros: Int
    var completedPomodoros: Int = 0
    var isCompleted: Bool = false
    var createdAt: Date = Date()
}

struct DailyFocusStat: Codable, Equatable {
    var pomodoroCount: Int = 0
    var focusMinutes: Int = 0
}

struct DayChartItem: Identifiable {
    let id: String
    let label: String
    let count: Int
    let isToday: Bool
}

struct PersistedPomodoroState: Codable {
    var settings: PomodoroSettings
    var mode: PomodoroMode
    var isRunning: Bool
    var endDate: Date?
    var totalSeconds: TimeInterval
    var remainingSeconds: TimeInterval
    var cycleCount: Int
    var tasks: [FocusTask]
    var selectedTaskID: UUID?
    var history: [String: DailyFocusStat]
}
