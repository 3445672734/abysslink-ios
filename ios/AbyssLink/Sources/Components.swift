import SwiftUI
import UIKit

// MARK: - 按钮

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct PrimaryActionButton: View {
    var text: String
    var glyph: Glyph?
    var loading: Bool = false
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if loading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(Palette.inkOnBone)
                        .scaleEffect(0.7)
                } else if let glyph {
                    AbyssGlyph(glyph: glyph, tint: Palette.inkOnBone, size: 15, strokeWidth: 1.7)
                }
                Text(loading ? "处理中…" : text)
                    .font(Typo.titleMedium)
                    .foregroundStyle(Palette.inkOnBone)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Palette.bone)
                    .shadow(color: Palette.bone.opacity(0.18), radius: 14, y: 5)
            }
            .opacity(enabled ? 1 : 0.5)
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled || loading)
    }
}

struct GlassIconButton: View {
    var glyph: Glyph
    var tint: Color = Palette.boneDim
    var size: CGFloat = 42
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            GlassPill(cornerRadius: size / 2) {
                AbyssGlyph(glyph: glyph, tint: tint, size: size * 0.42, strokeWidth: 1.5)
                    .frame(width: size, height: size)
            }
        }
        .buttonStyle(PressableStyle(scale: 0.92))
    }
}

// MARK: - 输入

struct AbyssField: View {
    var label: String
    var placeholder: String
    @Binding var value: String
    var error: String?
    var isSecure: Bool = false
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType?
    var submitLabel: SubmitLabel = .next
    var onSubmit: (() -> Void)?

    @State private var revealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(label)
                    .font(Typo.labelSmall)
                    .tracking(1.1)
                    .foregroundStyle(error == nil ? Palette.fogDeep : Palette.coral)
                Spacer(minLength: 4)
                if let error {
                    Text(error)
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.coral)
                        .lineLimit(1)
                }
            }
            HStack(spacing: 9) {
                Group {
                    if isSecure && !revealed {
                        SecureField("", text: $value, prompt: Text(placeholder).foregroundColor(Palette.fogDeep.opacity(0.6)))
                    } else {
                        TextField("", text: $value, prompt: Text(placeholder).foregroundColor(Palette.fogDeep.opacity(0.6)))
                    }
                }
                .font(Typo.body)
                .foregroundStyle(Palette.bone)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(keyboard)
                .textContentType(contentType)
                .submitLabel(submitLabel)
                .onSubmit { onSubmit?() }

                if isSecure {
                    Button {
                        revealed.toggle()
                    } label: {
                        AbyssGlyph(
                            glyph: revealed ? .face : .lock,
                            tint: Palette.fogDeep,
                            size: 15,
                            strokeWidth: 1.4
                        )
                    }
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Palette.bone.opacity(0.045))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(error == nil ? Palette.bone.opacity(0.10) : Palette.coral.opacity(0.55), lineWidth: 1)
                    }
            }
        }
    }
}

// MARK: - 列表行

struct MenuRow: View {
    var glyph: Glyph
    var tint: Color
    var title: String
    var subtitle: String? = nil
    var trailing: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(tint.opacity(0.10))
                    .overlay {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(tint.opacity(0.20), lineWidth: 1)
                    }
                    .overlay {
                        AbyssGlyph(glyph: glyph, tint: tint, size: 17, strokeWidth: 1.5)
                    }
                    .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(Typo.sans(14, weight: .medium))
                        .foregroundStyle(Palette.bone)
                    if let subtitle {
                        Text(subtitle)
                            .font(Typo.sans(11))
                            .foregroundStyle(Palette.fog)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 6)
                if let trailing {
                    Text(trailing)
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.fogDeep)
                }
                AbyssGlyph(glyph: .chevronRight, tint: Palette.fogDeep, size: 13, strokeWidth: 1.4)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct MenuDivider: View {
    var body: some View {
        Rectangle()
            .fill(Palette.bone.opacity(0.055))
            .frame(height: 1)
            .padding(.leading, 64)
    }
}

struct ToggleRow: View {
    var title: String
    var detail: String
    var glyph: Glyph
    var tint: Color
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(tint.opacity(0.09))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(tint.opacity(0.18), lineWidth: 1)
                }
                .overlay {
                    AbyssGlyph(glyph: glyph, tint: tint, size: 16, strokeWidth: 1.5)
                }
                .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Typo.sans(14, weight: .medium))
                    .foregroundStyle(Palette.bone)
                Text(detail)
                    .font(Typo.sans(11))
                    .foregroundStyle(Palette.fog)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Palette.tidal)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }
}

struct AbyssSlider: View {
    var label: String
    @Binding var value: Double
    var range: ClosedRange<Double>

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(Typo.labelSmall)
                    .tracking(1)
                    .foregroundStyle(Palette.fogDeep)
                Spacer()
                Text("\(Int(value))")
                    .font(Typo.labelMedium)
                    .foregroundStyle(Palette.brass)
            }
            Slider(value: $value, in: range)
                .tint(Palette.brass)
        }
    }
}

// MARK: - 空状态

struct EmptyState: View {
    var glyph: Glyph
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: 12) {
            AbyssGlyph(glyph: glyph, tint: Palette.fogDeep, size: 34, strokeWidth: 1.2)
            Text(title)
                .font(Typo.titleMedium)
                .foregroundStyle(Palette.boneDim)
            Text(message)
                .font(Typo.sans(12))
                .foregroundStyle(Palette.fogDeep)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
    }
}

// MARK: - 弹窗

struct AbyssDialog<Content: View>: View {
    var title: String
    var subtitle: String?
    var onDismiss: () -> Void
    let content: Content
    var actions: AnyView?

    init(
        title: String,
        subtitle: String? = nil,
        onDismiss: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onDismiss = onDismiss
        self.content = content()
        self.actions = nil
    }

    init<A: View>(
        title: String,
        subtitle: String? = nil,
        onDismiss: @escaping () -> Void,
        @ViewBuilder content: () -> Content,
        @ViewBuilder actions: () -> A
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onDismiss = onDismiss
        self.content = content()
        self.actions = AnyView(actions())
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(Typo.titleLarge)
                        .foregroundStyle(Palette.bone)
                    if let subtitle {
                        Text(subtitle)
                            .font(Typo.sans(11))
                            .foregroundStyle(Palette.fog)
                    }
                }
                content
                if let actions {
                    actions
                }
            }
            .padding(20)
            .frame(maxWidth: 360)
            .background {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.ultraThickMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Palette.ink.opacity(0.72))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    }
            }
            .padding(.horizontal, 26)
        }
    }
}

struct ConfirmDialog: View {
    var title: String
    var message: String
    var confirmLabel: String
    var danger: Bool = true
    var onConfirm: () -> Void
    var onDismiss: () -> Void

    var body: some View {
        AbyssDialog(title: title, subtitle: nil, onDismiss: onDismiss) {
            Text(message)
                .font(Typo.sans(13))
                .foregroundStyle(Palette.fog)
                .fixedSize(horizontal: false, vertical: true)
        } actions: {
            HStack(spacing: 10) {
                Button(action: onDismiss) {
                    Text("取消")
                        .font(Typo.sans(14, weight: .medium))
                        .foregroundStyle(Palette.boneDim)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(Palette.bone.opacity(0.06))
                        }
                }
                .buttonStyle(PressableStyle())

                Button(action: onConfirm) {
                    Text(confirmLabel)
                        .font(Typo.sans(14, weight: .semibold))
                        .foregroundStyle(danger ? Palette.coral : Palette.inkOnBone)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(danger ? Palette.coral.opacity(0.14) : Palette.bone)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .stroke(danger ? Palette.coral.opacity(0.4) : Color.clear, lineWidth: 1)
                                }
                        }
                }
                .buttonStyle(PressableStyle())
            }
        }
    }
}

// MARK: - 确认弹窗修饰符

extension View {
    func confirmDialog(
        isPresented: Binding<Bool>,
        title: String,
        message: String,
        confirmLabel: String,
        danger: Bool = true,
        onConfirm: @escaping () -> Void
    ) -> some View {
        overlay {
            if isPresented.wrappedValue {
                ConfirmDialog(
                    title: title,
                    message: message,
                    confirmLabel: confirmLabel,
                    danger: danger,
                    onConfirm: {
                        isPresented.wrappedValue = false
                        onConfirm()
                    },
                    onDismiss: { isPresented.wrappedValue = false }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.18), value: isPresented.wrappedValue)
    }
}

// MARK: - 顶部提示

struct ToastBar: View {
    var notice: RobotNotice

    private var color: Color {
        switch notice.tone {
        case .good: return Palette.tidal
        case .warn: return Palette.amber
        case .danger: return Palette.coral
        case .neutral: return Palette.boneDim
        }
    }

    var body: some View {
        HStack(spacing: 9) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
                .shadow(color: color.opacity(0.8), radius: 4)
            Text(notice.message)
                .font(Typo.sans(12))
                .foregroundStyle(Palette.bone)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background {
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    Capsule(style: .continuous)
                        .fill(Palette.ink.opacity(0.55))
                }
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(color.opacity(0.28), lineWidth: 1)
                }
        }
        .padding(.horizontal, 20)
    }
}

// MARK: - 详情页骨架

struct DetailScaffold<Content: View>: View {
    var overline: String
    var title: String
    var subtitle: String?
    var onBack: () -> Void
    var action: AnyView?
    let content: Content

    init(
        overline: String,
        title: String,
        subtitle: String? = nil,
        onBack: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.overline = overline
        self.title = title
        self.subtitle = subtitle
        self.onBack = onBack
        self.action = nil
        self.content = content()
    }

    init<A: View>(
        overline: String,
        title: String,
        subtitle: String? = nil,
        onBack: @escaping () -> Void,
        @ViewBuilder action: () -> A,
        @ViewBuilder content: () -> Content
    ) {
        self.overline = overline
        self.title = title
        self.subtitle = subtitle
        self.onBack = onBack
        self.action = AnyView(action())
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    GlassIconButton(glyph: .arrowLeft, tint: Palette.boneDim, size: 40, action: onBack)
                    VStack(alignment: .leading, spacing: 2) {
                        Overline(text: overline)
                        Text(title)
                            .font(Typo.headlineMedium)
                            .foregroundStyle(Palette.bone)
                    }
                    Spacer(minLength: 6)
                    if let action { action }
                }
                .padding(.top, 6)

                if let subtitle {
                    Text(subtitle)
                        .font(Typo.sans(12))
                        .foregroundStyle(Palette.fog)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                }

                content
                    .padding(.top, 6)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 44)
        }
        .scrollIndicators(.hidden)
    }
}

// MARK: - 鱼头像（手绘线稿）

struct FishMark: View {
    var color: Color = Palette.boneDim
    var lineWidth: CGFloat = 1.4

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            var body = Path()
            body.move(to: CGPoint(x: w * 0.14, y: h * 0.50))
            body.addQuadCurve(
                to: CGPoint(x: w * 0.70, y: h * 0.50),
                control: CGPoint(x: w * 0.42, y: h * 0.16)
            )
            body.addQuadCurve(
                to: CGPoint(x: w * 0.14, y: h * 0.50),
                control: CGPoint(x: w * 0.42, y: h * 0.84)
            )
            context.stroke(body, with: .color(color), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

            var tail = Path()
            tail.move(to: CGPoint(x: w * 0.70, y: h * 0.50))
            tail.addLine(to: CGPoint(x: w * 0.92, y: h * 0.30))
            tail.addQuadCurve(
                to: CGPoint(x: w * 0.92, y: h * 0.70),
                control: CGPoint(x: w * 0.80, y: h * 0.50)
            )
            tail.closeSubpath()
            context.stroke(tail, with: .color(color), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

            var eye = Path()
            eye.addEllipse(in: CGRect(x: w * 0.30, y: h * 0.44, width: w * 0.05, height: w * 0.05))
            context.fill(eye, with: .color(color))

            var gill = Path()
            gill.move(to: CGPoint(x: w * 0.40, y: h * 0.36))
            gill.addQuadCurve(
                to: CGPoint(x: w * 0.40, y: h * 0.64),
                control: CGPoint(x: w * 0.34, y: h * 0.50)
            )
            context.stroke(gill, with: .color(color.opacity(0.7)), style: StrokeStyle(lineWidth: lineWidth * 0.8, lineCap: .round))
        }
    }
}

struct ProfileAvatar: View {
    var user: User
    var size: CGFloat = 110
    var showOrbit: Bool = true

    var body: some View {
        ZStack {
            if showOrbit {
                Circle()
                    .stroke(Palette.brass.opacity(0.16), lineWidth: 1)
                    .frame(width: size + 22, height: size + 22)
                Circle()
                    .trim(from: 0.06, to: 0.40)
                    .stroke(Palette.tidal.opacity(0.65), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    .rotationEffect(.degrees(-30))
                    .frame(width: size + 22, height: size + 22)
            }
            Circle()
                .fill(Palette.cardSoft)
                .overlay {
                    Circle().stroke(Palette.bone.opacity(0.10), lineWidth: 1)
                }
                .frame(width: size, height: size)

            if let url = AvatarStore.url(for: user.avatarPath),
               let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else {
                FishMark(color: Palette.boneDim, lineWidth: 1.5)
                    .frame(width: size * 0.56, height: size * 0.42)
            }
        }
        .frame(width: size + 24, height: size + 24)
    }
}
