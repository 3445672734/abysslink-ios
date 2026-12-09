import SwiftUI
import UIKit

@main
struct AbyssLinkApp: App {
    @StateObject private var app = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .preferredColorScheme(.dark)
                .onAppear(perform: applyIdleTimer)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .background || phase == .inactive {
                        app.onAppBackground()
                    }
                }
                .onChange(of: app.settings.settings.keepScreenOn) { _, _ in
                    applyIdleTimer()
                }
        }
    }

    private func applyIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = app.settings.settings.keepScreenOn && app.auth.currentUser != nil
    }
}

struct RootView: View {
    @EnvironmentObject private var app: AppState
    @State private var showSplash = true

    var body: some View {
        ZStack {
            LiquidBackground()
            if showSplash || !app.auth.isReady {
                SplashView()
                    .transition(.opacity)
            } else if app.auth.currentUser == nil {
                AuthView(auth: app.auth)
                    .transition(.opacity)
            } else {
                MainShell()
                    .transition(.opacity)
            }
            toastLayer
        }
        .task {
            try? await Task.sleep(nanoseconds: 780_000_000)
            withAnimation(.easeInOut(duration: 0.45)) { showSplash = false }
        }
    }

    private var toastLayer: some View {
        VStack {
            if let toast = app.toast {
                ToastBar(notice: toast)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: app.toast?.id)
        .task(id: app.toast?.id) {
            guard app.toast != nil else { return }
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            withAnimation(.easeOut(duration: 0.3)) { app.toast = nil }
        }
    }
}

// MARK: - 启动页

struct SplashView: View {
    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let radius = min(size.width, size.height) / 2 - 2
                    for index in 0..<48 {
                        let angle = Double(index) * .pi * 2 / 48
                        let major = index % 6 == 0
                        let inner = radius
                        let outer = radius - (major ? 9 : 4)
                        var tick = Path()
                        tick.move(to: CGPoint(x: center.x + CGFloat(dcos(angle)) * inner, y: center.y + CGFloat(dsin(angle)) * inner))
                        tick.addLine(to: CGPoint(x: center.x + CGFloat(dcos(angle)) * outer, y: center.y + CGFloat(dsin(angle)) * outer))
                        context.stroke(
                            tick,
                            with: .color(major ? Palette.brass.opacity(0.5) : Palette.bone.opacity(0.12)),
                            lineWidth: 0.9
                        )
                    }
                    var ring = Path()
                    ring.addEllipse(in: CGRect(
                        x: center.x - radius + 2,
                        y: center.y - radius + 2,
                        width: (radius - 2) * 2,
                        height: (radius - 2) * 2
                    ))
                    context.stroke(ring, with: .color(Palette.bone.opacity(0.16)), lineWidth: 1)
                }
                .frame(width: 120, height: 120)

                FishMark(color: Palette.boneDim, lineWidth: 1.4)
                    .frame(width: 62, height: 46)
            }
            VStack(spacing: 6) {
                Text("池鱼潜航")
                    .font(Typo.headlineLarge)
                    .foregroundStyle(Palette.bone)
                HStack(spacing: 7) {
                    StatusDot(color: Palette.tidal, size: 5)
                    Text("正在校准深度基线")
                        .font(Typo.sans(12))
                        .foregroundStyle(Palette.fog)
                }
            }
            HStack(spacing: 5) {
                Capsule().fill(Palette.brass).frame(width: 20, height: 3)
                Capsule().fill(Palette.fogDeep.opacity(0.4)).frame(width: 5, height: 3)
                Capsule().fill(Palette.fogDeep.opacity(0.4)).frame(width: 5, height: 3)
            }
        }
    }
}

// MARK: - 主壳

struct MainShell: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                tabContent
                Spacer(minLength: 0)
            }
            .ignoresSafeArea(edges: .bottom)

            VStack {
                Spacer()
                BottomDock()
                    .padding(.bottom, 6)
            }
        }
        .overlay {
            if let detail = app.detail {
                detailLayer(detail)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
        }
        .animation(.easeOut(duration: 0.24), value: app.detail)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch app.tab {
        case .drive:
            DriveView()
        case .trail:
            TrailView()
        case .crew:
            CrewView()
        case .profile:
            ProfileView()
        }
    }

    @ViewBuilder
    private func detailLayer(_ detail: AppDetail) -> some View {
        ZStack {
            LiquidBackground()
            switch detail {
            case .editProfile:
                EditProfileView()
            case .device:
                DeviceView()
            case .preferences:
                PreferencesView()
            case .security:
                SecurityView()
            case .storage:
                StorageView()
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

// MARK: - 底部 dock

struct BottomDock: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        HStack(spacing: 9) {
            GlassPill(cornerRadius: 24) {
                HStack(spacing: 2) {
                    ForEach(MainTab.allCases) { tab in
                        Button {
                            if app.tab != tab {
                                Haptics.light()
                                app.select(tab)
                            }
                        } label: {
                            VStack(spacing: 3) {
                                AbyssGlyph(
                                    glyph: tab.glyph,
                                    tint: app.tab == tab ? Palette.bone : Palette.fog,
                                    size: 19,
                                    strokeWidth: app.tab == tab ? 1.7 : 1.4
                                )
                                Text(tab.label)
                                    .font(Typo.mono(8, weight: app.tab == tab ? .medium : .regular))
                                    .tracking(0.6)
                                    .foregroundStyle(app.tab == tab ? Palette.bone : Palette.fog)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background {
                                RoundedRectangle(cornerRadius: 17, style: .continuous)
                                    .fill(app.tab == tab ? Palette.bone.opacity(0.09) : Color.clear)
                            }
                        }
                        .buttonStyle(PressableStyle(scale: 0.94))
                    }
                }
                .padding(5)
                .frame(height: 66)
            }

            Button {
                Haptics.heavy()
                _ = app.link.emergencyStop()
            } label: {
                GlassPill(cornerRadius: 29) {
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color(hex: 0x502A27), Color(hex: 0x1A1414)],
                                    center: .center,
                                    startRadius: 2,
                                    endRadius: 30
                                )
                            )
                            .overlay {
                                Circle().stroke(Palette.coral.opacity(0.5), lineWidth: 1)
                            }
                            .frame(width: 46, height: 46)
                        VStack(spacing: 0) {
                            AbyssGlyph(glyph: .stop, tint: Palette.coral, size: 14, strokeWidth: 1.6)
                            Text("STOP")
                                .font(Typo.mono(7, weight: .medium))
                                .foregroundStyle(Palette.coral)
                        }
                    }
                    .frame(width: 58, height: 58)
                }
            }
            .buttonStyle(PressableStyle(scale: 0.92))
            .accessibilityLabel("急停 / 停止机器人")
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }
}
