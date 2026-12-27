import SwiftUI

struct TimerStageView: View {
    @Bindable var store: PomodoroStore
    var isCompact: Bool
    var onTapActiveTask: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: isCompact ? 18 : 24) {
            // Mode Segmented Picker
            Picker("计时模式", selection: Binding(
                get: { store.mode },
                set: { store.switchMode($0) }
            )) {
                ForEach(PomodoroMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 340)

            // Circular Dial
            TimerDialView(
                store: store,
                diameter: isCompact ? 268 : 308
            )

            // Active Focus Task Pill
            Button {
                onTapActiveTask?()
            } label: {
                HStack(spacing: 8) {
                    Circle()
                        .fill(store.mode.accentColor)
                        .frame(width: 8, height: 8)
                    if let task = store.activeTask {
                        Text("\(task.title) (\(task.completedPomodoros)/\(task.estimatedPomodoros))")
                            .lineLimit(1)
                            .foregroundStyle(.primary)
                            .fontWeight(.medium)
                    } else {
                        Text("未选择任务 · 自由专注")
                            .foregroundStyle(.secondary)
                    }
                }
                .font(.subheadline)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemFill), in: Capsule())
            }
            .buttonStyle(.plain)

            // Primary Controls
            HStack(spacing: 14) {
                SecondaryCircleButton(systemImage: "arrow.counterclockwise", label: "重置") {
                    store.resetTimer()
                }

                Button {
                    store.toggleTimer()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: store.isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 18, weight: .bold))
                        Text(store.primaryButtonTitle)
                            .font(.system(size: 17, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .frame(minWidth: 158, minHeight: 56)
                    .padding(.horizontal, 22)
                    .background(store.mode.accentColor, in: Capsule())
                    .shadow(color: store.mode.accentColor.opacity(0.32), radius: 12, y: 6)
                }
                .buttonStyle(.plain)

                Button {
                    store.addFiveMinutes()
                } label: {
                    Text("+5m")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .frame(width: 48, height: 48)
                        .background(Color(.secondarySystemFill), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("延长5分钟")

                SecondaryCircleButton(systemImage: "forward.end.fill", label: "跳过") {
                    store.skipCurrentPhase()
                }
            }

            // Ambient Sound Strip
            VStack(spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(AmbientSound.allCases) { sound in
                            let selected = store.ambientSound == sound
                            Button {
                                store.selectAmbient(sound)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: sound.symbolName)
                                        .font(.system(size: 12, weight: .semibold))
                                    Text(sound.title)
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .foregroundStyle(selected ? store.mode.accentColor : Color.secondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    selected ? Color(.systemBackground) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                )
                                .shadow(color: selected ? Color.black.opacity(0.08) : .clear, radius: 4, y: 1)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if store.ambientSound != .off {
                    HStack(spacing: 10) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Slider(
                            value: Binding(
                                get: { store.settings.ambientVolume },
                                set: { store.updateAmbientVolume($0) }
                            ),
                            in: 0.05...1.0
                        )
                        .tint(store.mode.accentColor)
                        Text("\(Int(round(store.settings.ambientVolume * 100)))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 38, alignment: .trailing)
                    }
                    .padding(.horizontal, 4)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(10)
            .background(Color(.secondarySystemFill).opacity(0.65), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .frame(maxWidth: 420)
            .animation(.easeInOut(duration: 0.2), value: store.ambientSound)
        }
        .padding(isCompact ? 16 : 28)
        .frame(maxWidth: .infinity)
    }
}

private struct SecondaryCircleButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 48, height: 48)
                .background(Color(.secondarySystemFill), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
