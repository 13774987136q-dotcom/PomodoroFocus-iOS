import SwiftUI

struct DeskModeView: View {
    let store: PomodoroStore
    @Environment(\.dismiss) private var dismiss
    @State private var showControls = true

    var body: some View {
        GeometryReader { geo in
            let dialSize = min(min(geo.size.width, geo.size.height) * 0.72, 440)

            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 28) {
                    TimerDialView(store: store, diameter: dialSize, isDeskMode: true)

                    if let task = store.activeTask {
                        Text(task.title)
                            .font(.headline)
                            .foregroundStyle(Color.white.opacity(0.75))
                            .lineLimit(1)
                            .padding(.horizontal, 20)
                    }

                    if showControls {
                        HStack(spacing: 20) {
                            Button {
                                store.resetTimer()
                            } label: {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 50, height: 50)
                                    .background(Color.white.opacity(0.14), in: Circle())
                            }

                            Button {
                                store.toggleTimer()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: store.isRunning ? "pause.fill" : "play.fill")
                                    Text(store.primaryButtonTitle)
                                        .fontWeight(.bold)
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 28)
                                .frame(height: 54)
                                .background(store.mode.accentColor, in: Capsule())
                            }

                            Button {
                                store.skipCurrentPhase()
                            } label: {
                                Image(systemName: "forward.end.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 50, height: 50)
                                    .background(Color.white.opacity(0.14), in: Circle())
                            }
                        }
                        .transition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Top-right exit button
                if showControls {
                    VStack {
                        HStack {
                            Spacer()
                            Button {
                                dismiss()
                            } label: {
                                Label("退出全屏", systemImage: "arrow.down.right.and.arrow.up.left")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(Color.white.opacity(0.16), in: Capsule())
                            }
                            .padding(.top, 16)
                            .padding(.trailing, 20)
                        }
                        Spacer()
                    }
                    .transition(.opacity)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showControls.toggle()
                }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }
}
