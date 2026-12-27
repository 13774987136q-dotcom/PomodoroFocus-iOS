import SwiftUI

struct SettingsView: View {
    @Bindable var store: PomodoroStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("快捷节奏预设") {
                    HStack(spacing: 10) {
                        PresetButton(
                            title: "经典",
                            subtitle: "25 / 5 分",
                            isActive: store.settings.focusMinutes == 25 && store.settings.shortBreakMinutes == 5,
                            accent: store.mode.accentColor
                        ) {
                            store.applyPreset(focus: 25, shortBreak: 5, longBreak: 15)
                        }
                        PresetButton(
                            title: "深度",
                            subtitle: "50 / 10 分",
                            isActive: store.settings.focusMinutes == 50 && store.settings.shortBreakMinutes == 10,
                            accent: store.mode.accentColor
                        ) {
                            store.applyPreset(focus: 50, shortBreak: 10, longBreak: 20)
                        }
                        PresetButton(
                            title: "轻量",
                            subtitle: "15 / 3 分",
                            isActive: store.settings.focusMinutes == 15 && store.settings.shortBreakMinutes == 3,
                            accent: store.mode.accentColor
                        ) {
                            store.applyPreset(focus: 15, shortBreak: 3, longBreak: 10)
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
                }

                Section("时长自定义") {
                    Stepper(value: $store.settings.focusMinutes, in: 5...90, step: 5) {
                        HStack {
                            Text("专注时长")
                            Spacer()
                            Text("\(store.settings.focusMinutes) 分钟")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }

                    Stepper(value: $store.settings.shortBreakMinutes, in: 1...30, step: 1) {
                        HStack {
                            Text("短休息")
                            Spacer()
                            Text("\(store.settings.shortBreakMinutes) 分钟")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }

                    Stepper(value: $store.settings.longBreakMinutes, in: 5...60, step: 5) {
                        HStack {
                            Text("长休息")
                            Spacer()
                            Text("\(store.settings.longBreakMinutes) 分钟")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }

                    Stepper(value: $store.settings.longBreakInterval, in: 2...8, step: 1) {
                        HStack {
                            Text("长休息间隔")
                            Spacer()
                            Text("每 \(store.settings.longBreakInterval) 轮")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                }

                Section("专注体验") {
                    Toggle("专注时保持屏幕常亮", isOn: $store.settings.keepScreenAwake)
                    Toggle("触感震动反馈", isOn: $store.settings.hapticsEnabled)
                    Toggle("自动开始休息", isOn: $store.settings.autoStartBreak)
                    Toggle("自动开始下一轮专注", isOn: $store.settings.autoStartFocus)
                }

                Section("声音与外观") {
                    HStack {
                        Picker("完成提示音", selection: $store.settings.chimeSound) {
                            ForEach(ChimeSound.allCases) { chime in
                                Text(chime.title).tag(chime)
                            }
                        }
                        Button {
                            AudioService.shared.playChime(store.settings.chimeSound)
                        } label: {
                            Image(systemName: "play.circle.fill")
                                .font(.title3)
                                .foregroundStyle(store.mode.accentColor)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("试听提示音")
                    }

                    Picker("外观主题", selection: $store.settings.appearance) {
                        ForEach(AppAppearance.allCases) { appearance in
                            Text(appearance.title).tag(appearance)
                        }
                    }
                }
            }
            .navigationTitle("番茄钟设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        store.refreshDurationIfIdle()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onChange(of: store.settings) { _, _ in
                store.refreshDurationIfIdle()
            }
        }
    }
}

private struct PresetButton: View {
    let title: String
    let subtitle: String
    let isActive: Bool
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                isActive ? accent.opacity(0.15) : Color(.secondarySystemFill),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isActive ? accent : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }
}
