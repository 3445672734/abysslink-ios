import SwiftUI
import UIKit

// MARK: - 色板（与 Android 端 Color.kt 一一对应）

enum Palette {
    static let ink = Color(hex: 0x08090A)
    static let inkRaised = Color(hex: 0x0E1011)
    static let card = Color(hex: 0x151719)
    static let cardSoft = Color(hex: 0x1B1D1F)
    static let line = Color(hex: 0x2A2C2E)
    static let lineSoft = Color(hex: 0x202224)
    static let bone = Color(hex: 0xF2EEE4)
    static let boneDim = Color(hex: 0xC8C3B9)
    static let fog = Color(hex: 0x979A9C)
    static let fogDeep = Color(hex: 0x74777A)
    static let brass = Color(hex: 0xD6B36A)
    static let brassDeep = Color(hex: 0x9B7B3D)
    static let tidal = Color(hex: 0x77D7C5)
    static let tidalDeep = Color(hex: 0x2C726A)
    static let coral = Color(hex: 0xFF7162)
    static let coralDeep = Color(hex: 0x7B302A)
    static let amber = Color(hex: 0xE8A552)
    static let inkOnBone = Color(hex: 0x121314)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

// MARK: - 字体

enum Typo {
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func sans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static let displayLarge = sans(42, weight: .light)
    static let displayMedium = sans(31, weight: .light)
    static let headlineLarge = sans(28, weight: .medium)
    static let headlineMedium = sans(22, weight: .medium)
    static let titleLarge = sans(18, weight: .medium)
    static let titleMedium = sans(16, weight: .medium)
    static let bodyLarge = sans(15)
    static let body = sans(14)
    static let bodySmall = sans(12)
    static let labelLarge = mono(12, weight: .medium)
    static let labelMedium = mono(10)
    static let labelSmall = mono(9)
}

// MARK: - 玻璃

/// 全屏流动光场：三团缓慢漂移的径向光斑，随手指位置做弹性偏移。
struct LiquidBackground: View {
    @State private var dragOffset: CGSize = .zero
    @State private var phase: Double = 0

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                Palette.ink.ignoresSafeArea()
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    let time = context.date.timeIntervalSinceReferenceDate
                    Canvas { canvas, canvasSize in
                        drawGlow(
                            canvas: &canvas,
                            center: CGPoint(
                                x: canvasSize.width * 0.28 + CGFloat(dsin(time * 0.09)) * 26 + dragOffset.width * 0.10,
                                y: canvasSize.height * 0.20 + CGFloat(dcos(time * 0.07)) * 22 + dragOffset.height * 0.08
                            ),
                            radius: canvasSize.width * 0.72,
                            color: Palette.tidal.opacity(0.16)
                        )
                        drawGlow(
                            canvas: &canvas,
                            center: CGPoint(
                                x: canvasSize.width * 0.80 + CGFloat(dcos(time * 0.08)) * 30 + dragOffset.width * -0.06,
                                y: canvasSize.height * 0.34 + CGFloat(dsin(time * 0.06)) * 24
                            ),
                            radius: canvasSize.width * 0.62,
                            color: Palette.brass.opacity(0.11)
                        )
                        drawGlow(
                            canvas: &canvas,
                            center: CGPoint(
                                x: canvasSize.width * 0.45 + CGFloat(dsin(time * 0.05)) * 34,
                                y: canvasSize.height * 0.86 + CGFloat(dcos(time * 0.09)) * 20 + dragOffset.height * -0.05
                            ),
                            radius: canvasSize.width * 0.85,
                            color: Palette.tidalDeep.opacity(0.20)
                        )
                    }
                    .blur(radius: 46)
                }
                LinearGradient(
                    colors: [Color.clear, Palette.ink.opacity(0.55), Palette.ink],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        withAnimation(.easeOut(duration: 0.5)) {
                            dragOffset = CGSize(
                                width: value.location.x - size.width / 2,
                                height: value.location.y - size.height / 2
                            )
                        }
                    }
                    .onEnded { _ in
                        withAnimation(.spring(response: 0.9, dampingFraction: 0.8)) {
                            dragOffset = .zero
                        }
                    }
            )
        }
        .ignoresSafeArea()
    }

    private func drawGlow(canvas: inout GraphicsContext, center: CGPoint, radius: CGFloat, color: Color) {
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        canvas.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(
                Gradient(colors: [color, color.opacity(0)]),
                center: center,
                startRadius: 0,
                endRadius: radius
            )
        )
    }
}

/// 液态玻璃卡片：真实背景模糊 + 描边 + 内侧高光。
struct GlassCard<Content: View>: View {
    var cornerRadius: CGFloat
    var dim: Double
    var padding: CGFloat
    let content: Content

    init(
        cornerRadius: CGFloat = 23,
        dim: Double = 0.64,
        padding: CGFloat = 0,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.dim = dim
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(Palette.ink.opacity(dim * 0.62))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.14), Color.white.opacity(0.03), Color.white.opacity(0.06)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    }
                    .shadow(color: Color.black.opacity(0.45), radius: 18, x: 0, y: 10)
                    .shadow(color: Color.white.opacity(0.03), radius: 1, x: 0, y: -1)
            }
    }
}

struct GlassPill<Content: View>: View {
    var cornerRadius: CGFloat
    let content: Content

    init(cornerRadius: CGFloat = 22, @ViewBuilder content: () -> Content) {
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    var body: some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(Palette.ink.opacity(0.42))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    }
            }
    }
}

// MARK: - 文本样式

struct Overline: View {
    var text: String
    var color: Color = Palette.fogDeep

    var body: some View {
        Text(text)
            .font(Typo.labelSmall)
            .tracking(1.3)
            .foregroundStyle(color)
    }
}

struct SectionLabel: View {
    var text: String
    var trailing: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(text)
                .font(Typo.labelMedium)
                .tracking(1.2)
                .foregroundStyle(Palette.fogDeep)
            Spacer(minLength: 8)
            if let trailing {
                Text(trailing)
                    .font(Typo.labelSmall)
                    .foregroundStyle(Palette.fogDeep.opacity(0.8))
            }
        }
        .padding(.horizontal, 2)
    }
}

struct TagPill: View {
    var text: String
    var color: Color = Palette.fogDeep

    var body: some View {
        Text(text)
            .font(Typo.labelSmall)
            .tracking(0.8)
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(color.opacity(0.10))
                    .overlay {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(color.opacity(0.22), lineWidth: 1)
                    }
            }
    }
}

struct StatusDot: View {
    var color: Color
    var size: CGFloat = 7

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .shadow(color: color.opacity(0.7), radius: 4)
    }
}

// MARK: - 触感

enum Haptics {
    // 复用同一个 generator：每次新建 + 不 prepare 时，首次触发经常被系统丢掉。
    private static let pressGenerator = UIImpactFeedbackGenerator(style: .medium)
    private static let heavyGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private static let notifyGenerator = UINotificationFeedbackGenerator()

    static func light() {
        pressGenerator.prepare()
        pressGenerator.impactOccurred(intensity: 1.0)
    }

    static func heavy() {
        heavyGenerator.prepare()
        heavyGenerator.impactOccurred(intensity: 1.0)
    }

    static func success() {
        notifyGenerator.prepare()
        notifyGenerator.notificationOccurred(.success)
    }
}
