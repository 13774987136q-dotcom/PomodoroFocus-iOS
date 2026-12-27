import SwiftUI

struct ContentView: View {
    @Bindable var store: PomodoroStore
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedTab: Int = 0
    @State private var showingSettings: Bool = false

    var body: some View {
        ZStack(alignment: .top) {
            if horizontalSizeClass == .regular {
                iPadSplitLayout
            } else {
                iPhoneTabLayout
            }

            // Floating Toast
            if let message = store.toastMessage {
                Text(message)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                    .shadow(color: Color.black.opacity(0.14), radius: 14, y: 6)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.toastMessage)
        .sheet(isPresented: $showingSettings) {
            SettingsView(store: store)
        }
        .fullScreenCover(isPresented: $store.isDeskMode) {
            DeskModeView(store: store)
        }
    }

    // MARK: - iPhone Adaptive Layout

    private var iPhoneTabLayout: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                ScrollView(showsIndicators: false) {
                    TimerStageView(
                        store: store,
                        isCompact: true,
                        onTapActiveTask: { selectedTab = 1 }
                    )
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle("番茄专注")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { sharedToolbar }
            }
            .tabItem {
                Label("专注", systemImage: "timer")
            }
            .tag(0)

            NavigationStack {
                ScrollView(showsIndicators: false) {
                    TasksView(store: store)
                        .padding(18)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .padding(16)
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle("专注任务")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { sharedToolbar }
            }
            .tabItem {
                Label("任务", systemImage: "checklist")
            }
            .tag(1)

            NavigationStack {
                ScrollView(showsIndicators: false) {
                    StatsView(store: store)
                        .padding(18)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .padding(16)
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle("专注记录")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { sharedToolbar }
            }
            .tabItem {
                Label("统计", systemImage: "chart.bar.fill")
            }
            .tag(2)
        }
        .tint(store.mode.accentColor)
    }

    // MARK: - iPad Split Workspace Layout

    private var iPadSplitLayout: some View {
        NavigationStack {
            GeometryReader { geo in
                HStack(alignment: .top, spacing: 24) {
                    // Left Stage: Focus Dial + Controls
                    ScrollView(showsIndicators: false) {
                        TimerStageView(store: store, isCompact: false)
                            .frame(minHeight: max(540, geo.size.height - 48))
                            .background(
                                Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 28, style: .continuous)
                            )
                    }
                    .frame(maxWidth: .infinity)

                    // Right Sidebar: Tasks + Weekly Stats
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            TasksView(store: store)
                                .padding(20)
                                .background(
                                    Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                                )

                            StatsView(store: store)
                                .padding(20)
                                .background(
                                    Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                                )
                        }
                    }
                    .frame(width: min(400, max(320, geo.size.width * 0.38)))
                }
                .padding(24)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("番茄专注")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { sharedToolbar }
        }
        .tint(store.mode.accentColor)
        .background(keyboardShortcutsLayer)
    }

    @ToolbarContentBuilder
    private var sharedToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Text("今日 \(store.todayStat.pomodoroCount) 🍅 · \(store.todayStat.focusMinutes)m")
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
        }

        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                store.isDeskMode = true
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
            }
            .accessibilityLabel("全屏摆件模式")

            Button {
                showingSettings = true
            } label: {
                Image(systemName: "gearshape")
            }
            .accessibilityLabel("番茄钟设置")
        }
    }

    // Hidden buttons enabling hardware keyboard shortcuts on iPad Magic Keyboard
    private var keyboardShortcutsLayer: some View {
        Group {
            Button("") { store.toggleTimer() }
                .keyboardShortcut("p", modifiers: .command)
            Button("") { store.resetTimer() }
                .keyboardShortcut("r", modifiers: .command)
            Button("") { store.skipCurrentPhase() }
                .keyboardShortcut("s", modifiers: .command)
            Button("") { store.isDeskMode.toggle() }
                .keyboardShortcut("f", modifiers: .command)
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .accessibilityHidden(true)
    }
}
