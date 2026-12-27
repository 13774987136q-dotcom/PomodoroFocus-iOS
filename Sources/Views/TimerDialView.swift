import SwiftUI

struct TimerDialView: View {
    let store: PomodoroStore
    var diameter: CGFloat = 280
    var isDeskMode: Bool = false

    private var lineWidth: CGFloat {
        isDeskMode ? 12 : 10
    }

    var body: some View {
        ZStack {
            // Subtle 60-tick precision dial ring
            ForEach(0..<60, id: \.self) { tick in
                let isMajor = tick % 5 == 0
                Capsule()
                    .fill(isDeskMode ? Color.white.opacity(isMajor ? 0.28 : 0.14) : Color.primary.opacity(isMajor ? 0.16 : 0.08))
                    .frame(width: isMajor ? 2.2 : 1.2, height: isMajor ? 8 : 5)
                    .offset(y: -(diameter / 2) + 4)
                    .rotationEffect(.degrees(Double(tick) * 6))
            }

            // Track Ring
            Circle()
                .stroke(
                    isDeskMode ? Color.white.opacity(0.14) : Color.primary.opacity(0.08),
                    lineWidth: lineWidth
                )
                .padding(16)

            // Animated Progress Ring
            Circle()
                .trim(from: 0, to: store.progress)
                .stroke(
                    store.mode.accentColor,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .padding(16)
                .animation(.linear(duration: 0.2), value: store.progress)
                .animation(.easeInOut(duration: 0.3), value: store.mode)

            // Center Readout
            VStack(spacing: isDeskMode ? 10 : 6) {
                Text(badgeText)
                    .font(.system(size: isDeskMode ? 15 : 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(store.mode.accentColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(store.mode.accentColor.opacity(isDeskMode ? 0.22 : 0.13), in: Capsule())

                Text(store.formattedTime)
                    .font(.system(size: isDeskMode ? diameter * 0.255 : diameter * 0.235, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(isDeskMode ? Color.white : Color.primary)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.easeOut(duration: 0.15), value: store.formattedTime)

                // Cycle Progress Dots
                HStack(spacing: 7) {
                    let totalDots = max(2, store.settings.longBreakInterval)
                    let doneInCycle = store.cycleCount % totalDots
                    ForEach(0..<totalDots, id: \.self) { idx in
                        let isDone = idx < doneInCycle
                        let isCurrent = idx == doneInCycle && store.mode == .focus
                        Circle()
                            .fill(isDone || isCurrent ? store.mode.accentColor : (isDeskMode ? Color.white.opacity(0.2) : Color.primary.opacity(0.12)))
                            .frame(width: isCurrent ? 9 : 7, height: isCurrent ? 9 : 7)
                    }
                }
                .padding(.top, 2)

                Text(hintText)
                    .font(.system(size: isDeskMode ? 14 : 12, weight: .medium))
                    .foregroundStyle(isDeskMode ? Color.white.opacity(0.55) : Color.secondary)
                    .monospacedDigit()
            }
            .padding(24)
        }
        .frame(width: diameter, height: diameter)
        .contentShape(Circle())
        .onTapGesture {
            store.toggleTimer()
        }
    }

    private var badgeText: String {
        if store.isRunning {
            return store.mode.runningBadge
        }
        if store.isPristine {
            return store.mode == .focus ? "准备专注" : store.mode.title
        }
        return "已暂停"
    }

    private var hintText: String {
        if let end = store.formattedEndClock {
            return end
        }
        return store.isPristine ? store.mode.idleHint : "已暂停 · 轻点表盘继续"
    }
}
