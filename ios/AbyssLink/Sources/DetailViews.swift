import SwiftUI
import UIKit

// MARK: - 我的资料

struct EditProfileView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var nickname = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var handle = ""
    @State private var groupName = ""
    @State private var teamNo = ""
    @State private var role = ""
    @State private var error: String?
    @State private var saved = false

    private var user: User { app.auth.currentUser ?? fallbackUser }

    var body: some View {
        DetailScaffold(
            overline: "PROFILE / EDIT",
            title: "我的资料",
            subtitle: "昵称、联系方式与编队署名都会写进小组身份卡，也会出现在航迹导出里。",
            onBack: { dismiss() }
        ) {
            AbyssField(label: "显示名 / CALLSIGN", placeholder: "最多 16 个字符", value: $nickname, error: error, contentType: .nickname)
            AbyssField(label: "手机号 / PHONE", placeholder: "11 位中国大陆手机号", value: $phone, error: nil, keyboard: .numberPad, contentType: .telephoneNumber)
            AbyssField(label: "邮箱 / EMAIL", placeholder: "用于投递验证码", value: $email, error: nil, keyboard: .emailAddress, contentType: .emailAddress)
            AbyssField(label: "个人标识 / HANDLE", placeholder: "@operator", value: $handle, error: nil)
            AbyssField(label: "编队名 / GROUP", placeholder: "池鱼实验室", value: $groupName, error: nil)
            AbyssField(label: "小组编号 / TEAM", placeholder: "智能243 · 07组", value: $teamNo, error: nil)
            AbyssField(label: "分工 / ROLE", placeholder: "App / 交互 / 链路", value: $role, error: nil, submitLabel: .done) {
                save()
            }
            PrimaryActionButton(text: saved ? "已保存" : "保存资料", glyph: .check, action: save)
            Text("账号 \(user.account) · 注册于 \(Format.fullTime(user.createdAt))")
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
        }
        .onAppear(perform: load)
    }

    private func load() {
        nickname = user.nickname
        phone = user.phone
        email = user.email
        handle = user.handle
        groupName = user.groupName
        teamNo = user.teamNo
        role = user.role
    }

    private func save() {
        error = nil
        saved = false
        let result = app.auth.updateProfile(
            nickname: nickname,
            phone: phone,
            email: email,
            handle: handle,
            groupName: groupName,
            teamNo: teamNo,
            role: role
        )
        if result.isSuccess {
            saved = true
            Haptics.success()
            app.link.emit("资料已更新", tone: .good)
        } else {
            error = result.message
            app.link.emit(result.message ?? "保存失败", tone: .danger)
        }
    }
}

// MARK: - 设备与链路

struct DeviceView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var mode: LinkMode = .simulator
    @State private var ip = "192.168.4.1"
    @State private var port = "8080"
    @State private var error: String?

    var body: some View {
        DetailScaffold(
            overline: "LINK / TCP",
            title: "设备与链路",
            subtitle: "ABYSS-LINK/1 是 UTF-8 行协议，一帧一行，用竖线分隔。手机接入机器人 WiFi 模块的热点后即可直连。",
            onBack: { dismiss() }
        ) {
            HStack(spacing: 8) {
                ForEach([LinkMode.simulator, LinkMode.tcp], id: \.self) { option in
                    Button {
                        mode = option
                    } label: {
                        Text(option.label)
                            .font(Typo.sans(13, weight: mode == option ? .semibold : .regular))
                            .foregroundStyle(mode == option ? Palette.bone : Palette.fog)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(mode == option ? Palette.bone.opacity(0.09) : Palette.bone.opacity(0.03))
                            }
                    }
                    .buttonStyle(PressableStyle())
                }
            }

            AbyssField(label: "模块 IP / HOST", placeholder: "192.168.4.1", value: $ip, error: error, keyboard: .numbersAndPunctuation)
            AbyssField(label: "透传端口 / PORT", placeholder: "8080", value: $port, error: nil, keyboard: .numberPad, submitLabel: .done) {
                save()
            }

            PrimaryActionButton(text: "保存并连接", glyph: .device, action: save)

            if app.link.state.isConnected {
                Button {
                    app.link.disconnect()
                } label: {
                    Text("断开当前链路")
                        .font(Typo.sans(13, weight: .medium))
                        .foregroundStyle(Palette.coral)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(Palette.coral.opacity(0.08))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .stroke(Palette.coral.opacity(0.22), lineWidth: 1)
                                }
                        }
                }
                .buttonStyle(PressableStyle())
            }

            GlassCard(cornerRadius: 20, dim: 0.68) {
                VStack(alignment: .leading, spacing: 9) {
                    SectionLabel(text: "协议速查 / FRAMES")
                    protocolLine("APP → ROV", "MOVE|seq|F/B/L/R|speed")
                    protocolLine("APP → ROV", "STOP|seq")
                    protocolLine("APP → ROV", "PING|seq|unixMillis")
                    protocolLine("ROV → APP", "ACK|seq|OK 或 PONG")
                    protocolLine("ROV → APP", "TLM|batt|tempX10|rssi|cm|speed")
                    protocolLine("ROV → APP", "ERR|code|message")
                }
                .padding(16)
            }
        }
        .onAppear {
            mode = app.settings.settings.linkMode
            ip = app.settings.settings.robotIp
            port = String(app.settings.settings.robotPort)
        }
    }

    private func protocolLine(_ direction: String, _ frame: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(direction)
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
                .frame(width: 66, alignment: .leading)
            Text(frame)
                .font(Typo.mono(11))
                .foregroundStyle(Palette.boneDim)
            Spacer(minLength: 0)
        }
    }

    private func save() {
        error = nil
        guard let portValue = Int(port), (1...65535).contains(portValue) else {
            error = "端口需在 1–65535 之间"
            return
        }
        if mode == .tcp && !isValidIPv4(ip) {
            error = "请输入有效的 IPv4 地址"
            return
        }
        app.link.disconnect()
        app.settings.update { settings in
            settings.linkMode = mode
            settings.robotIp = ip
            settings.robotPort = portValue
        }
        app.link.connect(config: DeviceConfig(mode: mode, ip: ip, port: portValue))
        app.link.emit("链路配置已保存", tone: .good)
    }

    private func isValidIPv4(_ value: String) -> Bool {
        let parts = value.trimmingCharacters(in: .whitespaces).split(separator: ".")
        guard parts.count == 4 else { return false }
        return parts.allSatisfy { part in
            guard let number = Int(part), number >= 0, number <= 255 else { return false }
            return part == "0" || !part.hasPrefix("0")
        }
    }
}

// MARK: - 触感与声效

struct PreferencesView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        DetailScaffold(
            overline: "SYSTEM / FEEDBACK",
            title: "触感与声效",
            subtitle: "这些偏好只影响本机反馈。安全看门狗与急停逻辑始终生效，不会被关闭。",
            onBack: { dismiss() }
        ) {
            SectionLabel(text: "触觉 / HAPTICS")
            GlassCard(cornerRadius: 22, dim: 0.67) {
                VStack(spacing: 0) {
                    ToggleRow(
                        title: "按键触感",
                        detail: "方向键按下、急停时提供触觉反馈",
                        glyph: .target,
                        tint: Palette.tidal,
                        isOn: bool(\.hapticsEnabled)
                    )
                    MenuDivider()
                    ToggleRow(
                        title: "回执提示音",
                        detail: "机器人确认指令时播放短促提示音",
                        glyph: .bell,
                        tint: Palette.brass,
                        isOn: bool(\.soundEnabled)
                    )
                }
            }

            SectionLabel(text: "安全与链路 / LINK")
            GlassCard(cornerRadius: 22, dim: 0.67) {
                VStack(spacing: 0) {
                    ToggleRow(
                        title: "断线自动重连",
                        detail: "非主动断开后 2.4 秒尝试恢复上一次链路",
                        glyph: .refresh,
                        tint: Palette.brass,
                        isOn: bool(\.autoReconnect)
                    )
                    MenuDivider()
                    ToggleRow(
                        title: "保持屏幕常亮",
                        detail: "驾驶期间不熄屏",
                        glyph: .power,
                        tint: Palette.tidal,
                        isOn: bool(\.keepScreenOn)
                    )
                }
            }

            SectionLabel(text: "体感 / TILT")
            GlassCard(cornerRadius: 22, dim: 0.67) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 11) {
                        AbyssGlyph(glyph: .gyro, tint: Palette.tidal, size: 17, strokeWidth: 1.5)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("体感方向反向")
                                .font(Typo.sans(14, weight: .medium))
                                .foregroundStyle(Palette.bone)
                            Text("若前后方向与直觉相反，可在这里镜像 pitch 轴")
                                .font(Typo.sans(11))
                                .foregroundStyle(Palette.fog)
                        }
                        Spacer()
                        Button {
                            app.settings.update { settings in
                                settings.invertGyroPitch.toggle()
                            }
                        } label: {
                            Text(app.settings.settings.invertGyroPitch ? "已反向" : "默认")
                                .font(Typo.labelSmall)
                                .foregroundStyle(app.settings.settings.invertGyroPitch ? Palette.brass : Palette.fog)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(
                                            app.settings.settings.invertGyroPitch
                                                ? Palette.brass.opacity(0.16)
                                                : Palette.bone.opacity(0.04)
                                        )
                                }
                        }
                        .buttonStyle(PressableStyle())
                    }
                    AbyssSlider(
                        label: "体感灵敏度 / RESPONSE",
                        value: Binding(
                            get: { app.settings.settings.gyroSensitivity * 100 },
                            set: { newValue in
                                app.settings.update { settings in settings.gyroSensitivity = newValue / 100 }
                            }
                        ),
                        range: 25...100
                    )
                    Text("灵敏度越高，较小的倾斜就会触发推进；死区会随灵敏度自动调整。")
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.fogDeep)
                }
                .padding(15)
            }

            Text("安全看门狗固定为 2.2 秒，急停按钮不受任何偏好影响。")
                .font(Typo.sans(11))
                .foregroundStyle(Palette.fogDeep)
                .padding(.horizontal, 2)
        }
    }

    private func bool(_ keyPath: WritableKeyPath<AppSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { app.settings.settings[keyPath: keyPath] },
            set: { newValue in app.settings.update { settings in settings[keyPath: keyPath] = newValue } }
        )
    }
}

// MARK: - 隐私与安全

struct SecurityView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var oldPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var error: String?
    @State private var saving = false

    private var user: User { app.auth.currentUser ?? fallbackUser }

    private var strength: Int {
        if newPassword.isEmpty { return 0 }
        if newPassword.count < 8 { return 1 }
        if newPassword.count < 12 { return 2 }
        return 3
    }

    var body: some View {
        DetailScaffold(
            overline: "SECURITY / LOCAL SESSION",
            title: "隐私与安全",
            subtitle: "密码不会被明文保存：本机使用 PBKDF2-SHA256 加盐摘要，验证码只存活于内存。",
            onBack: { dismiss() }
        ) {
            GlassCard(cornerRadius: 22, dim: 0.66) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 11) {
                        Circle()
                            .fill(Palette.tidal.opacity(0.10))
                            .overlay { Circle().stroke(Palette.tidal.opacity(0.22), lineWidth: 1) }
                            .overlay {
                                AbyssGlyph(glyph: .lock, tint: Palette.tidal, size: 18, strokeWidth: 1.5)
                            }
                            .frame(width: 42, height: 42)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(user.nickname)
                                .font(Typo.sans(15, weight: .medium))
                                .foregroundStyle(Palette.bone)
                            Text("@\(user.account) · 本地会话")
                                .font(Typo.sans(11))
                                .foregroundStyle(Palette.fog)
                        }
                        Spacer()
                        TagPill(text: "ON DEVICE", color: Palette.tidal)
                    }
                    HStack {
                        Overline(text: "REGISTERED")
                        Spacer()
                        Text(Format.fullTime(user.createdAt))
                            .font(Typo.labelMedium)
                            .foregroundStyle(Palette.boneDim)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Palette.bone.opacity(0.035))
                    }
                }
                .padding(16)
            }

            SectionLabel(text: "更换访问密钥 / ROTATE KEY")
            AbyssField(label: "当前密钥 / CURRENT", placeholder: "输入当前访问密钥", value: $oldPassword, error: error, isSecure: true)
            AbyssField(label: "新密钥 / NEW", placeholder: "6–32 位，不含空格", value: $newPassword, error: nil, isSecure: true)
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 50)
                        .fill(strengthColor(index))
                        .frame(height: 3)
                }
            }
            Text(strengthText)
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
            AbyssField(label: "再次输入 / CONFIRM", placeholder: "与上方一致", value: $confirmPassword, error: nil, isSecure: true, submitLabel: .done) {
                submit()
            }
            PrimaryActionButton(text: "保存新密钥", glyph: .lock, loading: saving, action: submit)

            SectionLabel(text: "登录状态 / SESSION")
            GlassCard(cornerRadius: 20, dim: 0.68) {
                HStack(spacing: 8) {
                    StatusDot(color: Palette.tidal, size: 6)
                    Text("当前设备在线")
                        .font(Typo.sans(13))
                        .foregroundStyle(Palette.boneDim)
                    Spacer()
                    Text("SESSION ACTIVE")
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.tidal)
                }
                .padding(16)
            }
        }
    }

    private var strengthText: String {
        switch strength {
        case 0: return "尚未输入新密钥"
        case 1: return "强度偏弱 · 建议至少 8 位并混合字符"
        case 2: return "强度中等 · 再加长一些更稳妥"
        default: return "强度良好 · 适合本机防护"
        }
    }

    private func strengthColor(_ index: Int) -> Color {
        guard strength > index else { return Palette.bone.opacity(0.08) }
        switch strength {
        case 1: return Palette.coral
        case 2: return Palette.brass
        default: return Palette.tidal
        }
    }

    private func submit() {
        guard !saving else { return }
        saving = true
        error = nil
        Task {
            let result = await app.auth.changePassword(
                oldPassword: oldPassword,
                newPassword: newPassword,
                confirmPassword: confirmPassword
            )
            await MainActor.run {
                saving = false
                if result.isSuccess {
                    oldPassword = ""
                    newPassword = ""
                    confirmPassword = ""
                    Haptics.success()
                } else {
                    error = result.message
                }
                app.link.emit(
                    result.message ?? (result.isSuccess ? "访问密钥已更换" : "更新失败"),
                    tone: result.isSuccess ? .good : .danger
                )
            }
        }
    }
}

// MARK: - 数据与存储

struct StorageView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var showClear = false
    @State private var showRemoveAvatar = false
    @State private var showExport = false
    @State private var payload = ""

    private var user: User { app.auth.currentUser ?? fallbackUser }
    private var logs: [CommandLog] { app.logs.logs }

    var body: some View {
        DetailScaffold(
            overline: "LOCAL DATA / STORAGE",
            title: "数据与存储",
            subtitle: "账号与航迹都保存在本机 Application Support 目录，不经过云端。",
            onBack: { dismiss() }
        ) {
            SectionLabel(text: "导出与快照 / EXPORT")
            GlassCard(cornerRadius: 21, dim: 0.69) {
                MenuRow(
                    glyph: .export,
                    tint: Palette.brass,
                    title: "导出完整 JSON 快照",
                    subtitle: "包含全部指令帧与回执（\(logs.count) 帧）"
                ) {
                    payload = app.logs.exportJSON()
                    showExport = true
                }
            }

            SectionLabel(text: "清理 / HOUSEKEEPING")
            GlassCard(cornerRadius: 21, dim: 0.69) {
                VStack(spacing: 0) {
                    MenuRow(
                        glyph: .trash,
                        tint: Palette.coral,
                        title: "清空指令日志",
                        subtitle: "删除全部原始帧与回执，账号与资料不受影响"
                    ) {
                        if logs.isEmpty {
                            app.link.emit("指令日志已经是空的")
                        } else {
                            showClear = true
                        }
                    }
                    MenuDivider()
                    MenuRow(
                        glyph: .camera,
                        tint: Palette.coral,
                        title: "移除自定义头像",
                        subtitle: user.avatarPath == nil ? "当前正在使用默认线稿头像" : "恢复白色线稿鱼头像"
                    ) {
                        if user.avatarPath == nil {
                            app.link.emit("当前没有自定义头像")
                        } else {
                            showRemoveAvatar = true
                        }
                    }
                }
            }

            HStack(spacing: 7) {
                TagPill(text: "LOCAL ONLY", color: Palette.tidal)
                TagPill(text: "NO CLOUD", color: Palette.brass)
                Spacer()
            }
        }
        .sheet(isPresented: $showExport) {
            VStack(spacing: 16) {
                Overline(text: "EXPORT / JSON")
                Text("快照已生成，共 \(logs.count) 帧")
                    .font(Typo.sans(13))
                    .foregroundStyle(Palette.boneDim)
                ShareLink(item: payload, subject: Text("池鱼潜航数据快照")) {
                    Text("导出 / 分享")
                        .font(Typo.sans(14, weight: .semibold))
                        .foregroundStyle(Palette.inkOnBone)
                        .frame(maxWidth: 280)
                        .frame(height: 48)
                        .background {
                            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.bone)
                        }
                }
            }
            .padding(26)
            .presentationDetents([.height(220)])
            .presentationBackground(Palette.ink)
        }
        .confirmDialog(
            isPresented: $showClear,
            title: "清空指令日志？",
            message: "所有原始帧和回执会被删除。该操作不可撤销。",
            confirmLabel: "清空日志"
        ) {
            app.logs.clear()
            app.link.emit("指令日志已清空")
        }
        .confirmDialog(
            isPresented: $showRemoveAvatar,
            title: "移除自定义头像？",
            message: "头像会恢复为内置线稿鱼，原图片将从应用私有目录删除。",
            confirmLabel: "移除头像"
        ) {
            let previous = user.avatarPath
            _ = app.auth.updateAvatar(path: nil)
            AvatarStore.delete(path: previous)
            app.link.emit("已恢复默认线稿头像")
        }
    }
}
