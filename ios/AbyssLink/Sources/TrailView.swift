import SwiftUI
import UIKit

private enum TrailFilter: String, CaseIterable, Hashable {
    case all, commands, system, unacked

    var label: String {
        switch self {
        case .all: return "全部"
        case .commands: return "指令"
        case .system: return "系统"
        case .unacked: return "未确认"
        }
    }
}

struct TrailView: View {
    @EnvironmentObject private var app: AppState

    @State private var filter: TrailFilter = .all
    @State private var selected: CommandLog?
    @State private var showClear = false
    @State private var showExport = false
    @State private var exportPayload = ""

    private var logs: [CommandLog] { app.logs.logs }
    private var commands: [CommandLog] { logs.filter(\.isCommand) }
    private var acked: Int { commands.filter { $0.status == .acked }.count }
    private var ackRate: Int { commands.isEmpty ? 0 : acked * 100 / commands.count }
    private var errors: Int { logs.filter { $0.status == .error || $0.status == .timeout }.count }

    private var filtered: [CommandLog] {
        switch filter {
        case .all: return logs
        case .commands: return logs.filter(\.isCommand)
        case .system: return logs.filter { !$0.isCommand }
        case .unacked:
            return logs.filter { $0.status == .pending || $0.status == .timeout || $0.status == .error }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 13) {
                header
                summary
                filterRow
                if filtered.isEmpty {
                    EmptyState(
                        glyph: .wave,
                        title: "还没有航迹",
                        message: "连接池鱼一号并按下第一枚方向键，原始帧会从这里开始记录。"
                    )
                } else {
                    ForEach(filtered) { log in
                        Button {
                            selected = log
                        } label: {
                            logRow(log)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .sheet(item: $selected) { log in
            LogDetailSheet(log: log)
                .presentationDetents([.height(460)])
                .presentationBackground(.clear)
        }
        .sheet(isPresented: $showExport) {
            VStack(spacing: 16) {
                Overline(text: "EXPORT / JSON")
                Text("航迹快照已生成，共 \(logs.count) 帧")
                    .font(Typo.sans(13))
                    .foregroundStyle(Palette.boneDim)
                ShareLink(item: exportPayload, subject: Text("池鱼潜航航迹"), message: Text("ABYSS-LINK/1 航迹导出")) {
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
            message: "全部原始帧与回执会被删除，账号与资料不受影响。该操作不可撤销。",
            confirmLabel: "确认清空"
        ) {
            app.logs.clear()
            app.link.emit("指令日志已清空")
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Overline(text: "TRAIL / FLIGHT ARCHIVE", color: Palette.fogDeep)
                Text("航迹")
                    .font(Typo.headlineLarge)
                    .foregroundStyle(Palette.bone)
            }
            Spacer()
            HStack(spacing: 8) {
                GlassIconButton(glyph: .export, tint: Palette.boneDim, size: 40) {
                    exportPayload = app.logs.exportJSON()
                    showExport = true
                }
                GlassIconButton(
                    glyph: .trash,
                    tint: logs.isEmpty ? Palette.fogDeep : Palette.boneDim,
                    size: 40
                ) {
                    if !logs.isEmpty { showClear = true }
                }
            }
        }
    }

    private var summary: some View {
        GlassCard(cornerRadius: 23, dim: 0.65) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    StatusDot(color: app.link.state.isConnected ? Palette.tidal : Palette.fogDeep, size: 6)
                    Overline(
                        text: app.link.state.isConnected ? "LIVE TELEMETRY" : "ARCHIVE MODE",
                        color: app.link.state.isConnected ? Palette.tidal : Palette.fog
                    )
                    Spacer()
                }
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .lastTextBaseline, spacing: 6) {
                            Text("\(commands.count)")
                                .font(Typo.mono(40, weight: .light))
                                .foregroundStyle(Palette.bone)
                            Text("COMMANDS")
                                .font(Typo.labelSmall)
                                .foregroundStyle(Palette.fogDeep)
                        }
                        HStack(spacing: 16) {
                            summaryMetric("确认率", "\(ackRate)%", ackRate >= 90 ? Palette.tidal : Palette.brass)
                            summaryMetric("异常", "\(errors)", errors > 0 ? Palette.coral : Palette.fog)
                        }
                    }
                    Spacer()
                    sparkline
                }
            }
            .padding(16)
        }
    }

    private func summaryMetric(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
            Text(value)
                .font(Typo.mono(15, weight: .medium))
                .foregroundStyle(color)
        }
    }

    private var sparkline: some View {
        Canvas { context, size in
            let recent = Array(logs.prefix(32).reversed())
            let barWidth = max(size.width / 40, 1.5)
            let gap = max((size.width - 32 * barWidth) / 31, 1)
            for index in 0..<32 {
                let x = CGFloat(index) * (barWidth + gap)
                let base = size.height * 0.18
                var height = base
                var color = Palette.bone.opacity(0.10)
                if index < recent.count {
                    let log = recent[index]
                    let latency = min(Double(log.latencyMs ?? 0), 2000)
                    height = base + CGFloat(latency / 2000) * size.height * 0.62 + CGFloat((log.seq % 7) * 1)
                    switch log.status {
                    case .acked: color = Palette.tidal.opacity(0.68)
                    case .error, .timeout: color = Palette.coral.opacity(0.8)
                    case .pending: color = Palette.brass.opacity(0.7)
                    default: color = Palette.bone.opacity(0.10)
                    }
                }
                let clipped = min(height, size.height)
                let rect = CGRect(x: x, y: size.height - clipped, width: barWidth, height: clipped)
                context.fill(Path(roundedRect: rect, cornerRadius: barWidth / 2), with: .color(color))
            }
        }
        .frame(width: 118, height: 52)
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(TrailFilter.allCases, id: \.self) { option in
                    Button {
                        filter = option
                    } label: {
                        HStack(spacing: 5) {
                            Text(option.label)
                                .font(Typo.sans(12, weight: filter == option ? .semibold : .regular))
                                .foregroundStyle(filter == option ? Palette.bone : Palette.fog)
                            if option == .unacked {
                                let count = logs.filter {
                                    $0.status == .error || $0.status == .timeout || $0.status == .pending
                                }.count
                                if count > 0 {
                                    Text("\(count)")
                                        .font(Typo.labelSmall)
                                        .foregroundStyle(Palette.coral)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(filter == option ? Palette.bone.opacity(0.10) : Palette.bone.opacity(0.035))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .stroke(
                                            filter == option ? Palette.bone.opacity(0.16) : Color.clear,
                                            lineWidth: 1
                                        )
                                }
                        }
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 1)
        }
    }

    private func logRow(_ log: CommandLog) -> some View {
        let accent: Color
        switch log.status {
        case .acked: accent = Palette.tidal
        case .error: accent = Palette.coral
        case .timeout: accent = Palette.amber
        case .pending: accent = Palette.brass
        case .info: accent = Palette.fog
        }
        return GlassCard(cornerRadius: 18, dim: 0.70) {
            HStack(alignment: .top, spacing: 11) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(Format.time(log.at))
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.fogDeep)
                    Text(log.command)
                        .font(Typo.mono(12, weight: .medium))
                        .foregroundStyle(Palette.bone)
                        .lineLimit(1)
                    if let response = log.response, !response.isEmpty {
                        Text(response)
                            .font(Typo.mono(10))
                            .foregroundStyle(Palette.fogDeep)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 6)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(log.status.rawValue)
                        .font(Typo.labelSmall)
                        .foregroundStyle(accent)
                    if let latency = log.latencyMs {
                        Text("\(latency) ms")
                            .font(Typo.labelSmall)
                            .foregroundStyle(Palette.fogDeep)
                    }
                    Text("#\(log.seq)")
                        .font(Typo.labelSmall)
                        .foregroundStyle(Palette.fogDeep.opacity(0.7))
                }
            }
            .padding(13)
        }
    }
}

struct LogDetailSheet: View {
    let log: CommandLog
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Overline(text: "FRAME / DETAIL")
                Spacer()
                Button { dismiss() } label: {
                    AbyssGlyph(glyph: .close, tint: Palette.fog, size: 14, strokeWidth: 1.6)
                }
            }
            HStack(spacing: 7) {
                TagPill(text: log.kind.rawValue, color: Palette.brass)
                TagPill(text: log.status.rawValue, color: Palette.tidal)
                Spacer()
                Text("#\(log.seq)")
                    .font(Typo.labelSmall)
                    .foregroundStyle(Palette.fogDeep)
            }
            detailLine("时间", Format.fullTime(log.at))
            detailLine("会话", "#\(log.sessionId)")
            detailLine("方向", log.direction?.label ?? "—")
            detailLine("推进", "\(log.speed)%")
            detailLine("延迟", log.latencyMs.map { "\($0) ms" } ?? "—")
            codeBlock("SENT", log.command)
            if let response = log.response {
                codeBlock("RECEIVED", response)
            }
            Spacer(minLength: 0)
        }
        .padding(22)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThickMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Palette.ink.opacity(0.82))
                }
        }
        .padding(.horizontal, 12)
    }

    private func detailLine(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
                .frame(width: 60, alignment: .leading)
            Text(value)
                .font(Typo.sans(13))
                .foregroundStyle(Palette.boneDim)
            Spacer()
        }
    }

    private func codeBlock(_ label: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(Typo.labelSmall)
                .foregroundStyle(Palette.fogDeep)
            Text(text)
                .font(Typo.mono(12))
                .foregroundStyle(Palette.bone)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(11)
                .background {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Palette.bone.opacity(0.045))
                }
        }
    }
}
