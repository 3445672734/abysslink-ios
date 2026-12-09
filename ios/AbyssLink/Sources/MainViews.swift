import PhotosUI
import SwiftUI
import UIKit

// MARK: - 编队

private struct CrewMember: Identifiable {
    let id: String
    let name: String
    let role: String
    let status: String
    let accent: Color
    let quote: String
    let duty: String
    let initial: String
    let isSelf: Bool
}

struct CrewView: View {
    @EnvironmentObject private var app: AppState

    @State private var showEditor = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                identityCard
                roster
                fieldNotes
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showEditor) {
            CrewEditSheet()
                .presentationDetents([.large])
                .presentationBackground(.clear)
        }
    }

    private var user: User { app.auth.currentUser ?? fallbackUser }

    private var members: [CrewMember] {
        app.crewMembers.enumerated().map { index, draft in
            let displayName = draft.name.isEmpty ? user.nickname : draft.name
            return CrewMember(
                id: draft.id,
                name: displayName,
                role: draft.role,
                status: draft.status,
                accent: accentColor(index),
                quote: "",
                duty: draft.role,
                initial: String(displayName.prefix(1)),
                isSelf: index == 0
            )
        }
    }

    private func accentColor(_ index: Int) -> Color {
        switch index {
        case 0: return Palette.tidal
        case 1: return Palette.brass
        default: return Palette.coral
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Overline(text: "CREW / MISSION 07", color: Palette.fogDeep)
                Text("编队")
                    .font(Typo.headlineLarge)
                    .foregroundStyle(Palette.bone)
            }
            Spacer()
            GlassPill(cornerRadius: 12) {
                HStack(spacing: 6) {
                    StatusDot(color: Palette.tidal, size: 5)
                    Text("W15 / ACTIVE")
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.boneDim)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
            }
        }
    }

    private var identityCard: some View {
        GlassCard(cornerRadius: 27, dim: 0.60) {
            VStack(alignment: .leading, spacing: 15) {
                HStack(spacing: 13) {
                    ZStack {
                        Circle().fill(Palette.brass.opacity(0.10))
                        Circle().stroke(Palette.brass.opacity(0.32), lineWidth: 1)
                        Circle()
                            .trim(from: 0.08, to: 0.42)
                            .stroke(Palette.tidal.opacity(0.8), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                            .rotationEffect(.degrees(-40))
                        Text("07")
                            .font(Typo.mono(21, weight: .medium))
                            .foregroundStyle(Palette.bone)
                    }
                    .frame(width: 58, height: 58)

                    VStack(alignment: .leading, spacing: 3) {
                        Overline(text: "池鱼实验室 / POOL FISH LAB", color: Palette.brass)
                        Text("把水面之下的信号，接成一条线。")
                            .font(Typo.sans(16, weight: .medium))
                            .foregroundStyle(Palette.bone)
                        Text("广东职业技术学院 · 智能制造学院 · 智能 243")
                            .font(Typo.sans(11))
                            .foregroundStyle(Palette.fog)
                    }
                }

                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 2) {
                        Overline(text: "MISSION")
                        Text("移动机器人控制终端")
                            .font(Typo.sans(12))
                            .foregroundStyle(Palette.boneDim)
                    }
                    Spacer()
                    statInline("\(app.logs.logs.filter(\.isCommand).count)", "FRAMES")
                    statInline("\(ackRate)%", "ACK")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(Palette.bone.opacity(0.035))
                        .overlay {
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .stroke(Palette.bone.opacity(0.07), lineWidth: 1)
                        }
                }

                HStack(spacing: 8) {
                    HStack(spacing: -8) {
                        ForEach(members) { member in
                            Circle()
                                .fill(Color(hex: 0x15191A))
                                .overlay {
                                    Circle().stroke(Color(hex: 0x0B0D0E), lineWidth: 1)
                                }
                                .overlay {
                                    Text(member.initial)
                                        .font(Typo.labelSmall)
                                        .foregroundStyle(member.accent)
                                }
                                .frame(width: 28, height: 28)
                        }
                    }
                    Text("三人编队 · 当前值班 \(user.nickname)")
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.fog)
                    Spacer()
                    StatusDot(color: Palette.tidal, size: 5)
                    Text("SYNCED")
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.tidal)
                }
            }
            .padding(18)
        }
    }

    private func statInline(_ value: String, _ label: String) -> some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(value)
                .font(Typo.mono(16, weight: .medium))
                .foregroundStyle(Palette.bone)
            Text(label)
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
        }
        .padding(.leading, 16)
    }

    private var roster: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                SectionLabel(text: "值班编组 / CREW ROSTER", trailing: "\(members.count) MEMBERS")
                Button {
                    showEditor = true
                } label: {
                    HStack(spacing: 4) {
                        AbyssGlyph(glyph: .edit, tint: Palette.brass, size: 11, strokeWidth: 1.4)
                        Text("编辑")
                            .font(Typo.labelSmall)
                            .foregroundStyle(Palette.brass)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background { Capsule().fill(Palette.brass.opacity(0.10)) }
                }
                .buttonStyle(PressableStyle())
            }
            GlassCard(cornerRadius: 24, dim: 0.67) {
                VStack(spacing: 0) {
                    ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(member.accent.opacity(0.12))
                                .overlay {
                                    Circle().stroke(member.accent.opacity(0.24), lineWidth: 1)
                                }
                                .overlay {
                                    Text(member.initial)
                                        .font(Typo.sans(15, weight: .medium))
                                        .foregroundStyle(member.accent)
                                }
                                .frame(width: 42, height: 42)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(member.name)
                                        .font(Typo.sans(15, weight: .medium))
                                        .foregroundStyle(Palette.bone)
                                    if member.isSelf {
                                        Text("YOU")
                                            .font(Typo.labelSmall)
                                            .foregroundStyle(Palette.brass)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 1)
                                            .background {
                                                RoundedRectangle(cornerRadius: 4)
                                                    .fill(Palette.brass.opacity(0.14))
                                            }
                                    }
                                }
                                Text(member.role)
                                    .font(Typo.sans(11))
                                    .foregroundStyle(Palette.fog)
                            }
                            Spacer()
                            Text(member.status)
                                .font(Typo.labelSmall)
                                .foregroundStyle(member.accent)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        if index != members.count - 1 {
                            Rectangle()
                                .fill(Palette.bone.opacity(0.055))
                                .frame(height: 1)
                                .padding(.leading, 70)
                        }
                    }
                }
            }
        }
    }

    private var fieldNotes: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(text: "实训坐标 / FIELD NOTES")
            GlassCard(cornerRadius: 24, dim: 0.68) {
                VStack(alignment: .leading, spacing: 12) {
                    fieldNote("实训时间", "2026.12.07 — 12.18")
                    fieldNote("实训地点", "实训楼 2-103")
                    fieldNote("指导教师", "刘备、李理")
                    fieldNote("小组编号", "智能 243 · 第 07 组")
                    Rectangle().fill(Palette.bone.opacity(0.06)).frame(height: 1)
                    HStack(spacing: 7) {
                        AbyssGlyph(glyph: .info, tint: Palette.brass, size: 13, strokeWidth: 1.4)
                        Text("功能实现 50% · 出勤 20% · 报告 20% · 纪律与 6S 10%")
                            .font(Typo.sans(11))
                            .foregroundStyle(Palette.fog)
                    }
                }
                .padding(17)
            }
        }
    }

    private func fieldNote(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
                .frame(width: 78, alignment: .leading)
            Text(value)
                .font(Typo.sans(13))
                .foregroundStyle(Palette.boneDim)
            Spacer()
        }
    }

    private var ackRate: Int {
        let commands = app.logs.logs.filter(\.isCommand)
        let acked = commands.filter { $0.status == .acked }.count
        return commands.isEmpty ? 0 : acked * 100 / commands.count
    }
}

// MARK: - 编队编辑

struct CrewEditSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var drafts: [CrewMemberDraft] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Overline(text: "CREW / EDIT", color: Palette.brass)
                Spacer()
                Button { dismiss() } label: {
                    AbyssGlyph(glyph: .close, tint: Palette.fog, size: 14, strokeWidth: 1.6)
                }
            }
            Text("编辑值班编组")
                .font(Typo.headlineMedium)
                .foregroundStyle(Palette.bone)
            Text("名字留空时显示当前操作员昵称；状态可写 ON DECK / BUILDING / STANDBY 之类。")
                .font(Typo.sans(11))
                .foregroundStyle(Palette.fogDeep)

            ScrollView {
                VStack(spacing: 14) {
                    ForEach($drafts) { $draft in
                        VStack(alignment: .leading, spacing: 9) {
                            Overline(text: "成员 \(memberIndex(draft.id))", color: Palette.fogDeep)
                            AbyssField(label: "姓名", placeholder: "留空则用当前操作员", value: $draft.name, error: nil)
                            AbyssField(label: "分工", placeholder: "嵌入式 / STM32", value: $draft.role, error: nil)
                            AbyssField(label: "状态", placeholder: "ON DECK", value: $draft.status, error: nil)
                        }
                        .padding(14)
                        .background {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Palette.bone.opacity(0.035))
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            PrimaryActionButton(text: "保存编队", glyph: .check, action: save)
            Button {
                drafts = CrewDefaults.members
            } label: {
                Text("恢复默认三人")
                    .font(Typo.sans(12))
                    .foregroundStyle(Palette.fog)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
            }
            .buttonStyle(PressableStyle())
        }
        .padding(22)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThickMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Palette.ink.opacity(0.82))
                }
        }
        .padding(.horizontal, 10)
        .padding(.top, 12)
        .onAppear { drafts = app.crewMembers }
    }

    private func memberIndex(_ id: String) -> String {
        if let index = drafts.firstIndex(where: { $0.id == id }) {
            return "\(index + 1)"
        }
        return "?"
    }

    private func save() {
        app.updateCrew(drafts)
        Haptics.success()
        dismiss()
    }
}

let fallbackUser = User(
    id: 0,
    account: "guest",
    nickname: "操作员",
    phone: "",
    email: "",
    handle: "@guest",
    groupName: "池鱼实验室",
    teamNo: "智能243 · 07组",
    role: "App / 交互 / 链路",
    avatarPath: nil,
    createdAt: 0
)

// MARK: - 我的

struct ProfileView: View {
    @EnvironmentObject private var app: AppState

    @State private var pickedItem: PhotosPickerItem?
    @State private var showLogout = false

    private var user: User { app.auth.currentUser ?? fallbackUser }

    private var ackRate: Int {
        let commands = app.logs.logs.filter(\.isCommand)
        let acked = commands.filter { $0.status == .acked }.count
        return commands.isEmpty ? 0 : acked * 100 / commands.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                topBar
                identity
                avatarButton
                menuCardOne
                menuCardTwo
                footer
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .onChange(of: pickedItem) { _, newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    let path = AvatarStore.save(image: image, userId: user.id)
                    _ = app.auth.updateAvatar(path: path)
                    app.link.emit("头像已更新", tone: .good)
                } else {
                    app.link.emit("图片读取失败，请换一张试试", tone: .danger)
                }
                await MainActor.run { pickedItem = nil }
            }
        }
        .confirmDialog(
            isPresented: $showLogout,
            title: "结束本次潜航？",
            message: "当前会话将关闭，机器人会收到停转指令。本机档案与航迹仍会保留。",
            confirmLabel: "退出登录"
        ) {
            app.logout()
        }
    }

    private var topBar: some View {
        HStack {
            GlassIconButton(glyph: .grid, tint: Palette.boneDim, size: 40) {
                app.select(.crew)
            }
            Spacer()
            Overline(text: "PROFILE / 07")
            Spacer()
            Button {
                app.open(.editProfile)
            } label: {
                GlassPill(cornerRadius: 12) {
                    HStack(spacing: 6) {
                        AbyssGlyph(glyph: .edit, tint: Palette.boneDim, size: 13, strokeWidth: 1.4)
                        Text("编辑")
                            .font(Typo.sans(12))
                            .foregroundStyle(Palette.bone)
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 9)
                }
            }
            .buttonStyle(PressableStyle())
        }
    }

    private var identity: some View {
        VStack(spacing: 12) {
            ProfileAvatar(user: user, size: 118, showOrbit: true)
            Text(user.nickname)
                .font(Typo.sans(29, weight: .light))
                .foregroundStyle(Palette.bone)
            Text("+86 \(user.maskedPhone)  ·  \(user.handle)")
                .font(Typo.sans(12))
                .foregroundStyle(Palette.fog)
            HStack(spacing: 8) {
                Rectangle().fill(Palette.brass.opacity(0.55)).frame(width: 13, height: 1)
                Text("\(user.groupName) · \(user.teamNo)")
                    .font(Typo.labelSmall)
                    .foregroundStyle(Palette.brass)
                Rectangle().fill(Palette.brass.opacity(0.55)).frame(width: 13, height: 1)
            }
            Text("\(user.role) · ACK \(ackRate)%")
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    private var avatarButton: some View {
        PhotosPicker(selection: $pickedItem, matching: .images) {
            GlassPill(cornerRadius: 18) {
                HStack(spacing: 13) {
                    AbyssGlyph(glyph: .camera, tint: Palette.brass, size: 19, strokeWidth: 1.5)
                    Text("更换头像")
                        .font(Typo.titleMedium)
                        .foregroundStyle(Palette.brass)
                    Spacer()
                    Text("PHOTO PICKER")
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.fogDeep)
                }
                .padding(.horizontal, 17)
                .frame(height: 55)
            }
        }
        .buttonStyle(PressableStyle())
        .padding(.top, 4)
    }

    private var menuCardOne: some View {
        GlassCard(cornerRadius: 23, dim: 0.64) {
            VStack(spacing: 0) {
                MenuRow(
                    glyph: .user,
                    tint: Palette.coral,
                    title: "我的资料",
                    subtitle: "昵称、联系方式与编队署名"
                ) { app.open(.editProfile) }
                MenuDivider()
                MenuRow(
                    glyph: .device,
                    tint: Palette.brass,
                    title: "设备与链路",
                    subtitle: "\(app.settings.settings.linkMode.label) · \(app.link.state.endpoint)",
                    trailing: app.link.state.isConnected ? "已连接" : "未连接"
                ) { app.open(.device) }
                MenuDivider()
                MenuRow(
                    glyph: .wave,
                    tint: Color(hex: 0x6C9BD8),
                    title: "航迹档案",
                    subtitle: "查看原始指令、ACK 与遥测",
                    trailing: "\(app.logs.logs.count) 帧"
                ) { app.select(.trail) }
            }
        }
    }

    private var menuCardTwo: some View {
        GlassCard(cornerRadius: 23, dim: 0.64) {
            VStack(spacing: 0) {
                MenuRow(
                    glyph: .bell,
                    tint: Palette.coral,
                    title: "触感与声效",
                    subtitle: "按键震动、回执提示与安全设置"
                ) { app.open(.preferences) }
                MenuDivider()
                MenuRow(
                    glyph: .lock,
                    tint: Palette.boneDim,
                    title: "隐私与安全",
                    subtitle: "访问密钥与本机会话"
                ) { app.open(.security) }
                MenuDivider()
                MenuRow(
                    glyph: .database,
                    tint: Palette.tidal,
                    title: "数据与存储",
                    subtitle: "导出航迹、清理本机记录"
                ) { app.open(.storage) }
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Text("DIVE SAFE · COME BACK")
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
            Button {
                showLogout = true
            } label: {
                Text("退出当前操作员")
                    .font(Typo.sans(12))
                    .foregroundStyle(Palette.coral.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
            }
            .buttonStyle(PressableStyle())
            Text("BUILD 1.0.0 / SM 243 · GROUP 07")
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep.opacity(0.6))
        }
        .padding(.top, 6)
    }
}
