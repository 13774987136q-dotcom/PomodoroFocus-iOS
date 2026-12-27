import SwiftUI

struct StatsView: View {
    let store: PomodoroStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("专注记录")
                    .font(.headline)
                Spacer()
                Text("近 7 天")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            // 3 KPI Boxes
            HStack(spacing: 10) {
                KPIBox(value: "\(store.todayStat.pomodoroCount)", label: "今日番茄")
                KPIBox(value: "\(store.todayStat.focusMinutes)", label: "今日分钟")
                KPIBox(value: "\(store.currentStreak)", label: "连续天数")
            }

            // 7-Day Mini Bar Chart
            let days = store.lastSevenDays
            let maxCount = max(4, days.map(\.count).max() ?? 4)

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(days) { item in
                    let ratio = item.count > 0 ? max(0.14, Double(item.count) / Double(maxCount)) : 0.06
                    VStack(spacing: 6) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color(.secondarySystemFill))
                                .frame(maxWidth: 26, maxHeight: .infinity)

                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(store.mode.accentColor.opacity(item.isToday ? 1.0 : 0.45))
                                .frame(maxWidth: 26)
                                .frame(height: CGFloat(ratio) * 68)
                                .animation(.spring(response: 0.4), value: item.count)
                        }
                        .frame(height: 68)

                        Text(item.label)
                            .font(.caption2.weight(item.isToday ? .bold : .medium))
                            .foregroundStyle(item.isToday ? Color.primary : Color.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("\(item.label) 完成 \(item.count) 个番茄")
                }
            }
            .padding(.top, 4)
        }
    }
}

private struct KPIBox: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.primary)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemFill), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
