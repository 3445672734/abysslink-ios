import SwiftUI
import UIKit

struct AuthView: View {
    @ObservedObject var auth: AuthStore

    private enum AuthMode: Hashable {
        case login, register
    }

    @State private var mode: AuthMode = .login
    @State private var account = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var nickname = ""
    @State private var code = ""
    @State private var errors: [String: String] = [:]
    @State private var loading = false
    @State private var ticket: VerificationTicket?
    @State private var showCodeSheet = false
    @State private var banner: String?
    @State private var codeCountdown: Int = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                modeSwitch
                fields

                if let banner {
                    Text(banner)
                        .font(Typo.sans(12))
                        .foregroundStyle(Palette.coral)
                        .padding(.horizontal, 2)
                }

                PrimaryActionButton(
                    text: mode == .login ? "发送验证码并登录" : "发送验证码并注册",
                    glyph: .shield,
                    loading: loading,
                    enabled: !loading,
                    action: submit
                )

                if mode == .login {
                    Button {
                        fillDemo()
                    } label: {
                        HStack(spacing: 7) {
                            AbyssGlyph(glyph: .face, tint: Palette.brass, size: 14, strokeWidth: 1.4)
                            Text("使用演示账号")
                                .font(Typo.sans(12, weight: .medium))
                                .foregroundStyle(Palette.brass)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                    }
                    .buttonStyle(PressableStyle())
                }

                Text("验证码在本机生成并通过玻璃弹窗投递，只存活于内存；账号摘要在本机用 PBKDF2-SHA256 加盐保存，不存明文。")
                    .font(Typo.sans(11))
                    .foregroundStyle(Palette.fogDeep)
                    .padding(.horizontal, 2)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 22)
            .padding(.top, 40)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showCodeSheet) {
            codeSheet
                .presentationDetents([.height(320)])
                .presentationBackground(.clear)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(Palette.brass.opacity(0.2), lineWidth: 1)
                        .frame(width: 54, height: 54)
                    FishMark(color: Palette.boneDim, lineWidth: 1.3)
                        .frame(width: 30, height: 22)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Overline(text: "POOL FISH LAB / ACCESS", color: Palette.brass)
                    Text("池鱼潜航")
                        .font(Typo.headlineLarge)
                        .foregroundStyle(Palette.bone)
                }
            }
            Text("移动机器人控制终端 · 操作员身份校验")
                .font(Typo.sans(12))
                .foregroundStyle(Palette.fog)
        }
        .padding(.bottom, 6)
    }

    private var modeSwitch: some View {
        HStack(spacing: 6) {
            segmentButton(.login, label: "登录")
            segmentButton(.register, label: "注册")
        }
        .padding(4)
        .background {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Palette.bone.opacity(0.03))
                .overlay {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Palette.bone.opacity(0.07), lineWidth: 1)
                }
        }
    }

    private func segmentButton(_ option: AuthMode, label: String) -> some View {
        Button {
            if mode != option {
                mode = option
                errors = [:]
                banner = nil
            }
        } label: {
            Text(label)
                .font(Typo.sans(13, weight: mode == option ? .semibold : .regular))
                .foregroundStyle(mode == option ? Palette.bone : Palette.fog)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(mode == option ? Palette.bone.opacity(0.09) : Color.clear)
                }
        }
        .buttonStyle(PressableStyle())
    }

    @ViewBuilder
    private var fields: some View {
        VStack(spacing: 13) {
            AbyssField(
                label: "操作员编号 / OPERATOR",
                placeholder: "字母开头，3–20 位",
                value: $account,
                error: errors["account"],
                contentType: .username,
                onSubmit: { errors["account"] = nil }
            )
            AbyssField(
                label: "访问密钥 / ACCESS KEY",
                placeholder: "6–32 位，不含空格",
                value: $password,
                error: errors["password"],
                isSecure: true,
                contentType: .password
            )
            if mode == .register {
                AbyssField(
                    label: "再次输入 / CONFIRM KEY",
                    placeholder: "与上方一致",
                    value: $confirmPassword,
                    error: errors["confirm"],
                    isSecure: true,
                    contentType: .newPassword
                )
                AbyssField(
                    label: "手机号 / PHONE",
                    placeholder: "11 位中国大陆手机号",
                    value: $phone,
                    error: errors["phone"],
                    keyboard: .numberPad,
                    contentType: .telephoneNumber
                )
                AbyssField(
                    label: "邮箱 / EMAIL",
                    placeholder: "用于投递验证码",
                    value: $email,
                    error: errors["email"],
                    keyboard: .emailAddress,
                    contentType: .emailAddress
                )
                AbyssField(
                    label: "显示名 / CALLSIGN",
                    placeholder: "最多 16 个字符",
                    value: $nickname,
                    error: errors["nickname"],
                    contentType: .nickname
                )
            }
            HStack(alignment: .bottom, spacing: 10) {
                AbyssField(
                    label: "六位验证码 / OTP",
                    placeholder: "6 位数字",
                    value: $code,
                    error: errors["code"],
                    keyboard: .numberPad,
                    contentType: .oneTimeCode,
                    submitLabel: .done,
                    onSubmit: submit
                )
                Button {
                    requestCode()
                } label: {
                    VStack(spacing: 2) {
                        Text(codeCountdown > 0 ? "\(codeCountdown)s" : "获取")
                            .font(Typo.sans(13, weight: .semibold))
                            .foregroundStyle(codeCountdown > 0 ? Palette.fogDeep : Palette.brass)
                        Text("CODE")
                            .font(Typo.labelSmall)
                            .foregroundStyle(Palette.fogDeep)
                    }
                    .frame(width: 66, height: 50)
                    .background {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Palette.brass.opacity(codeCountdown > 0 ? 0.04 : 0.10))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(Palette.brass.opacity(0.24), lineWidth: 1)
                            }
                    }
                }
                .buttonStyle(PressableStyle())
                .disabled(codeCountdown > 0)
            }
        }
    }

    private var codeSheet: some View {
        VStack(spacing: 16) {
            HStack {
                Overline(text: "LOCAL OTP / 本机投递", color: Palette.tidal)
                Spacer()
                Button {
                    showCodeSheet = false
                } label: {
                    AbyssGlyph(glyph: .close, tint: Palette.fog, size: 14, strokeWidth: 1.6)
                }
            }
            Text(ticket?.code ?? "------")
                .font(Typo.mono(38, weight: .semibold))
                .tracking(9)
                .foregroundStyle(Palette.bone)
                .padding(.vertical, 4)
            Text("课程环境没有短信/邮件网关，验证码在此展示。5 分钟内有效，最多 5 次尝试。")
                .font(Typo.sans(11))
                .foregroundStyle(Palette.fog)
                .multilineTextAlignment(.center)
            PrimaryActionButton(text: "我已记下", glyph: nil) {
                showCodeSheet = false
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThickMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(Palette.ink.opacity(0.78))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Palette.tidal.opacity(0.22), lineWidth: 1)
                }
        }
        .padding(.horizontal, 14)
    }

    // MARK: 动作

    private func fillDemo() {
        account = "yuyu"
        password = "123456"
        code = ""
        errors = [:]
        requestCode()
    }

    private func requestCode() {
        errors = [:]
        banner = nil
        switch mode {
        case .login:
            let result = auth.requestLoginCode(account: account)
            if let message = result.message, result.ticket == nil {
                errors["account"] = message
                banner = message
                return
            }
            if let ticket = result.ticket {
                present(ticket)
            }
        case .register:
            let result = auth.requestRegistrationCode(
                account: account,
                password: password,
                confirmPassword: confirmPassword,
                phone: phone,
                email: email
            )
            if let message = result.message, result.ticket == nil {
                mapError(message)
                banner = message
                return
            }
            if let ticket = result.ticket {
                present(ticket)
            }
        }
    }

    private func present(_ ticket: VerificationTicket) {
        self.ticket = ticket
        showCodeSheet = true
        codeCountdown = 60
        countdown()
    }

    private func countdown() {
        Task { @MainActor in
            while codeCountdown > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                codeCountdown = max(0, codeCountdown - 1)
            }
        }
    }

    private func submit() {
        guard !loading else { return }
        errors = [:]
        banner = nil
        loading = true
        Task {
            let outcome: AuthOutcome
            switch mode {
            case .login:
                outcome = await auth.login(account: account, password: password, code: code)
            case .register:
                outcome = await auth.register(
                    account: account,
                    password: password,
                    confirmPassword: confirmPassword,
                    phone: phone,
                    email: email,
                    nickname: nickname,
                    code: code
                )
            }
            await MainActor.run {
                loading = false
                if outcome.isSuccess {
                    Haptics.success()
                } else if let message = outcome.message {
                    mapError(message)
                    banner = message
                }
            }
        }
    }

    private func mapError(_ message: String) {
        if message.contains("验证码") {
            errors["code"] = message
        } else if message.contains("密钥") {
            errors["password"] = message
        } else if message.contains("手机") {
            errors["phone"] = message
        } else if message.contains("邮箱") {
            errors["email"] = message
        } else if message.contains("显示名") {
            errors["nickname"] = message
        } else {
            errors["account"] = message
        }
    }
}
