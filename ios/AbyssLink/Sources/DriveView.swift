import SwiftUI
import UIKit

struct DriveView: View {
    @EnvironmentObject private var app: AppState

    @State private var pressed: Direction?
    @State private var renewTask: Task<Void, Never>?
    @State private var speed: Double = 60
    @State private var showConnectSheet = false

    private var link: RobotLink { app.link }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                statusCard
                controlDisc
                telemetryRow
                speedRow
                tiltRow
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            speed = Double(link.state.speedPercent)
            if link.state.status == .disconnected {
                link.connect()
            }
        }
        .onDisappear {
            stopPress()
            app.onDriveDisappear()
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Overline(text: "HELM / DECK 01", color: Palette.fogDeep)
                Text("驾驶台")
                    .font(Typo.headlineLarge)
                    .foregroundStyle(Palette.bone)
            }
            Spacer()
            Button {
                showConnectSheet = true
            } label: {
                GlassPill(cornerRadius: 13) {
                    HStack(spacing: 6) {
                        StatusDot(color: link.state.isConnected ? Palette.tidal : Palette.fogDeep, size: 6)
                        Text(link.state.isConnected ? "已连接" : "未连接")
                            .font(Typo.labelSmall)
                            .foregroundStyle(link.state.isConnected ? Palette.tidal : Palette.fogDeep)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                }
            }
            .buttonStyle(PressableStyle())
        }
        .sheet(isPresented: $showConnectSheet) {
            LinkSheet()
                .presentationDetents([.height(430)])
                .presentationBackground(.clear)
        }
    }

    private var statusCard: some View {
        GlassCard(cornerRadius: 24, dim: 0.62) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Overline(
                            text: link.state.isConnected ? "LINK ACTIVE" : "LINK IDLE",
                            color: link.state.isConnected ? Palette.tidal : Palette.fogDeep
                        )
                        Text(link.state.endpoint)
                            .font(Typo.mono(13, weight: .medium))
                            .foregroundStyle(Palette.bone)
                        Text(link.state.mode.overline + " · " + link.state.mode.label)
                            .font(Typo.labelSmall)
                            .foregroundStyle(Palette.fogDeep)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("ACK")
                            .font(Typo.labelSmall)
                            .foregroundStyle(Palette.fogDeep)
                        Text(link.state.latencyMs.map { "\($0) ms" } ?? "—")
                            .font(Typo.mono(15, weight: .medium))
                            .foregroundStyle(link.state.latencyMs == nil ? Palette.fogDeep : Palette.brass)
                    }
                }

                HStack(spacing: 16) {
                    sessionTimer
                    Spacer()
                    if link.state.status == .error {
                        Text(link.state.error ?? "链路异常")
                            .font(Typo.sans(11))
                            .foregroundStyle(Palette.coral)
                            .lineLimit(2)
                            .multilineTextAlignment(.trailing)
                    } else if !link.state.isConnected {
                        Text("当前处于离线停泊态")
                            .font(Typo.sans(11))
                            .foregroundStyle(Palette.fogDeep)
                    }
                }
                .frame(minHeight: 20)
            }
            .padding(16)
        }
    }

    private var sessionTimer: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let start = link.state.connectedAt
            let seconds = start.map { Int(context.date.timeIntervalSince($0)) } ?? 0
            HStack(spacing: 6) {
                StatusDot(color: link.state.isConnected ? Palette.tidal : Palette.fogDeep, size: 5)
                Text(link.state.isConnected ? Format.duration(Double(seconds) * 1000) : "00:00")
                    .font(Typo.mono(13))
                    .foregroundStyle(Palette.boneDim)
                Text("SESSION")
                    .font(Typo.labelSmall)
                    .foregroundStyle(Palette.fogDeep)
            }
        }
    }

    private var controlDisc: some View {
        ZStack {
            discPlate
            discButton(.forward, glyph: .arrowUp, move: CGSize(width: 0, height: -96))
            discButton(.backward, glyph: .arrowDown, move: CGSize(width: 0, height: 96))
            discButton(.left, glyph: .arrowLeft, move: CGSize(width: -96, height: 0))
            discButton(.right, glyph: .arrowRight, move: CGSize(width: 96, height: 0))
            discCenter
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    private var discPlate: some View {
        Canvas { context, size in
            drawDisc(&context, size: size)
        }
        .frame(height: 292)
    }

    private var discCenter: some View {
        VStack(spacing: 2) {
            Text(link.state.activeDirection?.shortLabel ?? "停")
                .font(Typo.headlineMedium)
                .foregroundStyle(link.state.activeDirection == nil ? Palette.fogDeep : Palette.bone)
            Text("\(link.state.isConnected ? link.state.speedPercent : 0)%")
                .font(Typo.mono(12))
                .foregroundStyle(Palette.brass)
        }
    }

    private func drawDisc(_ context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = min(size.width, size.height) / 2 - 6

        var outer = Path()
        outer.addEllipse(in: CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        ))
        context.stroke(outer, with: .color(Palette.bone.opacity(0.10)), lineWidth: 1)

        for index in 0..<48 {
            let angle = Double(index) * .pi * 2 / 48 - .pi / 2
            let major = index % 6 == 0
            let inner = radius - (major ? 10 : 5)
            var tick = Path()
            let cosA = CGFloat(dcos(angle))
            let sinA = CGFloat(dsin(angle))
            tick.move(to: CGPoint(x: center.x + cosA * inner, y: center.y + sinA * inner))
            tick.addLine(to: CGPoint(x: center.x + cosA * radius, y: center.y + sinA * radius))
            let color = major ? Palette.brass.opacity(0.42) : Palette.bone.opacity(0.10)
            context.stroke(tick, with: .color(color), lineWidth: 0.9)
        }

        var innerRing = Path()
        innerRing.addEllipse(in: CGRect(
            x: center.x - radius * 0.42,
            y: center.y - radius * 0.42,
            width: radius * 0.84,
            height: radius * 0.84
        ))
        context.fill(innerRing, with: .color(Palette.ink.opacity(0.55)))
        context.stroke(innerRing, with: .color(Palette.bone.opacity(0.07)), lineWidth: 1)

        if let active = link.state.activeDirection {
            drawActiveArc(&context, center: center, radius: radius, direction: active)
        }
    }

    private func drawActiveArc(_ context: inout GraphicsContext, center: CGPoint, radius: CGFloat, direction: Direction) {
        let angle: Double
        switch direction {
        case .forward: angle = -.pi / 2
        case .backward: angle = .pi / 2
        case .left: angle = .pi
        case .right: angle = 0
        }
        var arc = Path()
        arc.addArc(
            center: center,
            radius: radius - 16,
            startAngle: .radians(angle - 0.32),
            endAngle: .radians(angle + 0.32),
            clockwise: false
        )
        context.stroke(arc, with: .color(Palette.tidal), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }

    private func discButton(_ direction: Direction, glyph: Glyph, move: CGSize) -> some View {
        let active = link.state.activeDirection == direction
        return ZStack {
            discFace(active: active)
            AbyssGlyph(
                glyph: glyph,
                tint: active ? Palette.tidal : Palette.boneDim,
                size: 20,
                strokeWidth: 1.6
            )
        }
        .frame(width: 58, height: 58)
        .offset(move)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in startPress(direction) }
                .onEnded { _ in stopPress() }
        )
        .accessibilityLabel(direction.label)
    }

    private func discFace(active: Bool) -> some View {
        let fillColor = active ? Palette.tidal.opacity(0.20) : Palette.bone.opacity(0.05)
        let strokeColor = active ? Palette.tidal.opacity(0.6) : Palette.bone.opacity(0.10)
        return Circle()
            .fill(fillColor)
            .overlay {
                Circle().stroke(strokeColor, lineWidth: 1)
            }
    }

    private var telemetryRow: some View {
        GlassCard(cornerRadius: 21, dim: 0.66) {
            HStack(spacing: 0) {
                metric("电量", link.state.telemetry.map { "\($0.batteryPercent)%" } ?? "—", Palette.tidal)
                divider
                metric(
                    "舱温",
                    link.state.telemetry.map { String(format: "%.1f°", $0.temperatureC) } ?? "—",
                    Palette.brass
                )
                divider
                metric("RSSI", link.state.telemetry.map { "\($0.rssiDbm)" } ?? "—", Palette.boneDim)
                divider
                metric("障碍", link.state.telemetry.map { "\($0.obstacleCm)cm" } ?? "—", Palette.coral)
            }
            .padding(.vertical, 13)
        }
    }

    private func metric(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
            Text(value)
                .font(Typo.mono(14, weight: .medium))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
    }

    private var divider: some View {
        Rectangle()
            .fill(Palette.bone.opacity(0.07))
            .frame(width: 1, height: 26)
    }

    private var speedRow: some View {
        GlassCard(cornerRadius: 20, dim: 0.68) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("推进速度 / THROTTLE")
                        .font(Typo.labelSmall)
                        .tracking(1)
                        .foregroundStyle(Palette.fogDeep)
                    Spacer()
                    Text("\(Int(speed))%")
                        .font(Typo.mono(13, weight: .medium))
                        .foregroundStyle(Palette.brass)
                }
                Slider(
                    value: $speed,
                    in: 20...100,
                    step: 5,
                    onEditingChanged: { editing in
                        if !editing { link.setSpeed(Int(speed)) }
                    }
                )
                .tint(Palette.brass)
                Text("按住方向键持续运动，松手立即下发 STOP；2.2 秒无续租会自动停车。")
                    .font(Typo.labelSmall)
                    .foregroundStyle(Palette.fogDeep)
            }
            .padding(15)
        }
    }

    private var tiltRow: some View {
        GlassCard(cornerRadius: 20, dim: 0.68) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    AbyssGlyph(glyph: .gyro, tint: Palette.tidal, size: 18, strokeWidth: 1.5)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("体感接管")
                            .font(Typo.sans(14, weight: .medium))
                            .foregroundStyle(Palette.bone)
                        Text(app.tilt.sensorLabel)
                            .font(Typo.labelSmall)
                            .foregroundStyle(Palette.fogDeep)
                    }
                    Spacer()
                    Button {
                        app.setControlMode(app.controlMode == .gyro ? .manual : .gyro)
                    } label: {
                        Text(app.controlMode.label)
                            .font(Typo.sans(12, weight: .semibold))
                            .foregroundStyle(app.controlMode == .gyro ? Palette.inkOnBone : Palette.boneDim)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(app.controlMode == .gyro ? Palette.tidal : Palette.bone.opacity(0.07))
                            }
                    }
                    .buttonStyle(PressableStyle())
                }

                if app.controlMode == .gyro {
                    HStack(spacing: 12) {
                        tiltMeter
                        Button {
                            app.calibrateGyro()
                        } label: {
                            Text("归中")
                                .font(Typo.labelMedium)
                                .foregroundStyle(Palette.brass)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Palette.brass.opacity(0.10))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .stroke(Palette.brass.opacity(0.24), lineWidth: 1)
                                        }
                                }
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
            }
            .padding(15)
        }
    }

    private var tiltMeter: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("ROLL \(Int(app.tilt.reading.rollDegrees))°")
                    .font(Typo.labelSmall)
                    .foregroundStyle(Palette.fogDeep)
                Spacer()
                Text("PITCH \(Int(app.tilt.reading.pitchDegrees))°")
                    .font(Typo.labelSmall)
                    .foregroundStyle(Palette.fogDeep)
            }
            GeometryReader { proxy in
                let width = proxy.size.width
                let center = width / 2
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.bone.opacity(0.07)).frame(height: 4)
                    Capsule()
                        .fill(Palette.tidal)
                        .frame(width: 8, height: 8)
                        .offset(x: center + min(max(app.tilt.reading.rollDegrees, -45), 45) / 45 * (width / 2) - 4)
                }
                .frame(height: 10)
            }
            .frame(height: 10)
        }
    }

    private func startPress(_ direction: Direction) {
        guard pressed == nil else { return }
        pressed = direction
        if app.settings.settings.hapticsEnabled { Haptics.light() }
        _ = link.press(direction)
        renewTask?.cancel()
        renewTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 600_000_000)
                await MainActor.run {
                    if pressed == direction { link.renewHold() }
                }
            }
        }
    }

    private func stopPress() {
        renewTask?.cancel()
        renewTask = nil
        guard pressed != nil else { return }
        pressed = nil
        link.release()
    }
}

// MARK: - 链路配置弹层

struct LinkSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var mode: LinkMode = .simulator
    @State private var ip = "192.168.4.1"
    @State private var port = "8080"
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Overline(text: "LINK / DEVICE", color: Palette.brass)
                Spacer()
                Button { dismiss() } label: {
                    AbyssGlyph(glyph: .close, tint: Palette.fog, size: 14, strokeWidth: 1.6)
                }
            }
            Text("设备与链路")
                .font(Typo.headlineMedium)
                .foregroundStyle(Palette.bone)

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

            if mode == .tcp {
                AbyssField(label: "模块 IP / HOST", placeholder: "192.168.4.1", value: $ip, error: error, keyboard: .numbersAndPunctuation)
                AbyssField(label: "透传端口 / PORT", placeholder: "8080", value: $port, error: nil, keyboard: .numberPad)
            } else {
                Text("仿真链路在本机模拟 ACK、遥测与错误帧，没有硬件也能完整演示。")
                    .font(Typo.sans(12))
                    .foregroundStyle(Palette.fog)
            }

            PrimaryActionButton(text: "保存并连接", glyph: .device, action: apply)
            Spacer(minLength: 0)
        }
        .padding(22)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThickMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(Palette.ink.opacity(0.8))
                }
                .overlay(alignment: .top) {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Color.white.opacity(0.10), lineWidth: 1)
                }
        }
        .padding(.horizontal, 12)
        .onAppear {
            mode = app.settings.settings.linkMode
            ip = app.settings.settings.robotIp
            port = String(app.settings.settings.robotPort)
        }
    }

    private func apply() {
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
        dismiss()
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
