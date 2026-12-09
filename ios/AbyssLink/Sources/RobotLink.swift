import Foundation
import Network
import UIKit

// MARK: - 传输抽象

enum TransportError: LocalizedError {
    case notConnected
    case connectTimeout

    var errorDescription: String? {
        switch self {
        case .notConnected: return "链路尚未建立"
        case .connectTimeout: return "连接超时，请确认手机与机器人处于同一 WiFi"
        }
    }
}

protocol RobotTransport: AnyObject {
    var onConnected: (() -> Void)? { get set }
    var onLine: ((String) -> Void)? { get set }
    var onDisconnect: ((String, Bool) -> Void)? { get set }
    func connect() async throws
    func send(_ frame: String) async throws
    func close()
}

/// 让 continuation 只被恢复一次。
final class OnceFlag {
    private let lock = NSLock()
    private var fired = false

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if fired { return false }
        fired = true
        return true
    }
}

// MARK: - TCP（Network.framework）

final class TcpTransport: RobotTransport {
    private let host: String
    private let port: UInt16
    private let queue = DispatchQueue(label: "com.chiyu.abysslink.tcp")
    private var connection: NWConnection?
    private var buffer = Data()
    private var closed = false

    var onConnected: (() -> Void)?
    var onLine: ((String) -> Void)?
    var onDisconnect: ((String, Bool) -> Void)?

    init(host: String, port: UInt16) {
        self.host = host
        self.port = port
    }

    func connect() async throws {
        guard let nwPort = NWEndpoint.Port(rawValue: port) else {
            throw TransportError.connectTimeout
        }
        let connection = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
        self.connection = connection
        let flag = OnceFlag()

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.stateUpdateHandler = { [weak self] state in
                switch state {
                case .ready:
                    if flag.claim() { continuation.resume() }
                    self?.onConnected?()
                    self?.receiveLoop()
                case let .failed(error):
                    if flag.claim() { continuation.resume(throwing: error) }
                    self?.handleClose(reason: error.localizedDescription)
                case .waiting:
                    // 继续等待网络可用；超时交给上层。
                    break
                case .cancelled:
                    if flag.claim() { continuation.resume(throwing: TransportError.notConnected) }
                    self?.handleClose(reason: "链路已取消")
                default:
                    break
                }
            }
            connection.start(queue: queue)
        }
    }

    func send(_ frame: String) async throws {
        guard let connection else { throw TransportError.notConnected }
        var payload = Data(frame.utf8)
        payload.append(0x0A)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.send(content: payload, completion: .contentProcessed { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            })
        }
    }

    func close() {
        closed = true
        connection?.cancel()
        connection = nil
    }

    private func receiveLoop() {
        connection?.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            if let data, !data.isEmpty {
                self.buffer.append(data)
                self.drainLines()
            }
            if let error {
                self.handleClose(reason: error.localizedDescription)
                return
            }
            if isComplete {
                self.handleClose(reason: "机器人关闭了链路")
                return
            }
            if !self.closed { self.receiveLoop() }
        }
    }

    private func drainLines() {
        while let index = buffer.firstIndex(of: 0x0A) {
            let lineData = buffer[buffer.startIndex..<index]
            buffer.removeSubrange(buffer.startIndex...index)
            guard let text = String(data: lineData, encoding: .utf8) else { continue }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { onLine?(trimmed) }
        }
    }

    private func handleClose(reason: String) {
        guard !closed else { return }
        closed = true
        onDisconnect?(reason, true)
    }
}

// MARK: - 仿真链路

final class SimulatedTransport: RobotTransport {
    private var timer: Timer?
    private var battery = 84.0
    private var temperature = 39.6
    private var rssi = -56
    private var obstacle = 132
    private var speed = 0
    private var closed = false

    var onConnected: (() -> Void)?
    var onLine: ((String) -> Void)?
    var onDisconnect: ((String, Bool) -> Void)?

    func connect() async throws {
        try? await Task.sleep(nanoseconds: 320_000_000)
        onConnected?()
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                self?.tick()
            }
        }
    }

    func send(_ frame: String) async throws {
        guard !closed else { throw TransportError.notConnected }
        let parts = frame.split(separator: "|").map(String.init)
        guard let head = parts.first else { return }
        if head == "MOVE", parts.count >= 4 {
            speed = Int(parts[3]) ?? 0
            obstacle = max(18, Int.random(in: 60...240))
        } else if head == "STOP" {
            speed = 0
        }
        if head == "MOVE" || head == "STOP" || head == "PING" {
            guard parts.count >= 2, let seq = Int(parts[1]) else { return }
            let status = head == "PING" ? "PONG" : "OK"
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
                self?.onLine?("ACK|\(seq)|\(status)")
            }
        }
    }

    func close() {
        closed = true
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard !closed else { return }
        battery = max(5, min(100, battery - 0.05))
        temperature = max(28, min(52, temperature + Double.random(in: -0.18...0.22)))
        rssi = max(-88, min(-38, rssi + Int.random(in: -2...2)))
        if speed == 0 { obstacle = min(320, obstacle + Int.random(in: -6...9)) }
        let frame = "TLM|\(Int(battery))|\(Int(temperature * 10))|\(rssi)|\(max(obstacle, 8))|\(speed)"
        onLine?(frame)
        if Int.random(in: 0..<28) == 0 {
            onLine?("ERR|E_OBS|front blocked")
        }
    }
}

// MARK: - 串行发送队列（保证 前进/停止 不乱序）

// MARK: - 机器人链路

private enum LinkTiming {
    static let heartbeat: TimeInterval = 4
    static let ackTimeout: TimeInterval = 2.5
    static let watchdog: TimeInterval = 2.2
}

@MainActor
final class RobotLink: ObservableObject {
    @Published private(set) var state = RobotLinkState()
    @Published var notice: RobotNotice?
    @Published private(set) var ackAt: Date?

    private let logStore: LogStore
    private let settingsStore: SettingsStore

    private var transport: RobotTransport?
    /// 所有出站帧在这里串成一条链：MainActor 上同步追加，天然保序。
    private var sendChain: Task<Void, Never> = Task {}

    private var sessionId = 0
    private var sessionSeq = 0
    private var sequence = 0
    private var pending: [Int: (logId: Int, sentAt: Date)] = [:]
    private var pendingPings: [Int: Date] = [:]

    private var watchdog: Task<Void, Never>?
    private var heartbeat: Task<Void, Never>?
    private var reconnect: Task<Void, Never>?
    private var connectTask: Task<Void, Never>?

    private var manualClose = false
    private var generation = 0
    private var lastConfig: DeviceConfig?
    private var waitingForReconnect = false

    init(logStore: LogStore, settingsStore: SettingsStore) {
        self.logStore = logStore
        self.settingsStore = settingsStore
        let settings = settingsStore.settings
        state.mode = settings.linkMode
        state.endpoint = settings.endpointLabel
    }

    // MARK: 连接

    func connect(config: DeviceConfig? = nil, automatic: Bool = false) {
        let settings = settingsStore.settings
        let target = config ?? DeviceConfig(mode: settings.linkMode, ip: settings.robotIp, port: settings.robotPort)

        if state.status == .connecting { return }
        if state.status == .connected {
            emit("链路已经建立，无需重复连接", tone: .neutral)
            return
        }
        if !automatic {
            reconnect?.cancel()
            reconnect = nil
        }
        manualClose = false
        lastConfig = target
        generation += 1
        let myGeneration = generation

        closeTransport(resolveReason: "链路切换")
        finishSession(reason: "链路切换")

        state.status = .connecting
        state.mode = target.mode
        state.endpoint = endpoint(of: target)
        state.connectedAt = nil
        state.error = nil
        state.activeDirection = nil
        state.telemetry = nil
        state.reconnectAttempt = automatic ? state.reconnectAttempt + 1 : 0

        connectTask?.cancel()
        connectTask = Task { [weak self] in
            guard let self else { return }
            do {
                let newTransport: RobotTransport
                switch target.mode {
                case .simulator:
                    newTransport = SimulatedTransport()
                case .tcp:
                    newTransport = TcpTransport(host: target.ip, port: UInt16(clamping: target.port))
                }
                newTransport.onConnected = { [weak self] in
                    Task { @MainActor in self?.handleConnected(target: target, generation: myGeneration) }
                }
                newTransport.onLine = { [weak self] line in
                    Task { @MainActor in self?.handle(line: line) }
                }
                newTransport.onDisconnect = { [weak self] reason, unexpected in
                    Task { @MainActor in
                        guard let self else { return }
                        if unexpected {
                            self.handleUnexpectedDisconnect(reason: reason, generation: myGeneration)
                        }
                    }
                }
                self.transport = newTransport
                try await newTransport.connect()
                if self.generation != myGeneration {
                    newTransport.close()
                }
            } catch {
                guard self.generation == myGeneration else { return }
                self.closeTransport(resolveReason: "连接失败")
                self.state.status = .error
                self.state.connectedAt = nil
                self.state.error = self.humanError(error)
                self.emit(
                    (automatic ? "自动重连失败：" : "连接失败：") + self.humanError(error),
                    tone: .danger
                )
            }
        }
    }

    func disconnect() {
        manualClose = true
        generation += 1
        connectTask?.cancel()
        connectTask = nil
        reconnect?.cancel()
        reconnect = nil
        waitingForReconnect = false
        let wasConnected = state.status == .connected
        let previous = transport
        if wasConnected, let previous {
            let seq = nextSequence()
            Task { try? await previous.send(RobotProtocol.stopFrame(seq: seq)) }
        }
        previous?.close()
        closeTransport(resolveReason: "操作员主动断开链路")
        finishSession(reason: "操作员主动断开链路")
        state.status = .disconnected
        state.connectedAt = nil
        state.activeDirection = nil
        state.telemetry = nil
        state.error = nil
        state.latencyMs = nil
        state.lastAckAt = nil
        state.reconnectAttempt = 0
        if wasConnected { emit("链路已断开，机器人进入停泊态") }
    }

    // MARK: 运动控制

    @discardableResult
    func press(_ direction: Direction) -> Bool {
        guard state.isConnected else {
            emit("请先建立机器人链路", tone: .warn)
            return false
        }
        if state.activeDirection == direction {
            renewHold()
            return true
        }
        state.activeDirection = direction
        state.sequence = nextSequence()
        enqueueMove(direction, speed: state.speedPercent)
        armWatchdog()
        return true
    }

    func renewHold() {
        if state.activeDirection != nil { armWatchdog() }
    }

    func release() {
        guard state.activeDirection != nil else { return }
        halt()
    }

    func steer(_ direction: Direction?, speedPercent: Int) {
        guard state.isConnected else { return }
        guard let direction else {
            if state.activeDirection != nil { halt() }
            return
        }
        let target = min(max(speedPercent, 20), 100)
        if state.activeDirection != direction {
            state.activeDirection = direction
            state.speedPercent = target
            state.sequence = nextSequence()
            enqueueMove(direction, speed: target)
            armWatchdog()
            return
        }
        renewHold()
        if abs(state.speedPercent - target) >= 10 {
            state.speedPercent = target
            state.sequence = nextSequence()
            enqueueMove(direction, speed: target)
        }
    }

    func setSpeed(_ percent: Int) {
        let clean = min(max(percent, 10), 100)
        state.speedPercent = clean
        if let active = state.activeDirection, state.isConnected {
            enqueueMove(active, speed: clean)
            armWatchdog()
        }
    }

    @discardableResult
    func emergencyStop(silent: Bool = false) -> Bool {
        watchdog?.cancel()
        watchdog = nil
        let connected = state.isConnected
        state.activeDirection = nil
        guard connected else {
            if !silent { emit("当前没有活动链路，机器人应处于离线停泊态", tone: .warn) }
            return false
        }
        enqueueStop()
        if !silent { emit("急停指令已发送 · 舱机停转", tone: .danger) }
        return true
    }

    func pauseMotion() {
        if state.activeDirection != nil { halt() }
    }

    func currentConfig() -> DeviceConfig {
        if let lastConfig { return lastConfig }
        let settings = settingsStore.settings
        return DeviceConfig(mode: settings.linkMode, ip: settings.robotIp, port: settings.robotPort)
    }

    func emit(_ message: String, tone: NoticeTone = .neutral) {
        notice = RobotNotice(message: message, tone: tone)
    }

    // MARK: 内部：发送

    private func nextSequence() -> Int {
        sequence += 1
        return sequence
    }

    private func enqueueMove(_ direction: Direction, speed: Int) {
        let seq = nextSequence()
        let frame = RobotProtocol.moveFrame(seq: seq, direction: direction, speed: speed)
        enqueue(frame: frame, seq: seq, direction: direction, speed: speed)
    }

    private func enqueueStop() {
        let seq = nextSequence()
        enqueue(frame: RobotProtocol.stopFrame(seq: seq), seq: seq, direction: nil, speed: 0)
    }

    private func enqueueSerial(_ operation: @escaping @Sendable () async -> Void) {
        let previous = sendChain
        sendChain = Task {
            await previous.value
            await operation()
        }
    }

    private func enqueue(frame: String, seq: Int, direction: Direction?, speed: Int) {
        guard sessionId != 0 else { return }
        let sid = sessionId
        let saved = logStore.record(CommandLog(
            sessionId: sid,
            seq: seq,
            at: Date().timeIntervalSince1970 * 1000,
            kind: .command,
            direction: direction,
            speed: speed,
            command: frame,
            response: nil,
            status: .pending
        ))
        pending[seq] = (logId: saved.id, sentAt: Date())

        enqueueSerial { [weak self] in
            guard let self else { return }
            guard let transport = await self.transport else {
                await MainActor.run {
                    self.logStore.resolve(id: saved.id, status: .error, response: nil, latencyMs: nil)
                    self.pending.removeValue(forKey: seq)
                }
                return
            }
            do {
                try await transport.send(frame)
                await MainActor.run { self.startAckTimeout(seq: seq) }
            } catch {
                await MainActor.run {
                    self.pending.removeValue(forKey: seq)
                    self.logStore.resolve(id: saved.id, status: .error, response: error.localizedDescription, latencyMs: nil)
                    self.emit("发送失败：\(error.localizedDescription)", tone: .danger)
                }
            }
        }
    }

    private func startAckTimeout(seq: Int) {
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(LinkTiming.ackTimeout * 1_000_000_000))
            guard let self else { return }
            await MainActor.run {
                guard let entry = self.pending.removeValue(forKey: seq) else { return }
                self.logStore.resolve(id: entry.logId, status: .timeout, response: nil, latencyMs: nil)
            }
        }
    }

    private func halt() {
        watchdog?.cancel()
        watchdog = nil
        guard state.activeDirection != nil else { return }
        state.activeDirection = nil
        enqueueStop()
    }

    private func armWatchdog() {
        watchdog?.cancel()
        watchdog = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(LinkTiming.watchdog * 1_000_000_000))
            guard let self else { return }
            await MainActor.run {
                guard self.state.activeDirection != nil else { return }
                self.state.activeDirection = nil
                self.enqueueStop()
                self.emit("安全看门狗触发，已自动停转", tone: .warn)
            }
        }
    }

    // MARK: 内部：接收

    private func handleConnected(target: DeviceConfig, generation myGeneration: Int) {
        guard generation == myGeneration else { return }
        guard state.status != .connected else { return }
        sequence = 0
        sessionSeq += 1
        sessionId = sessionSeq
        pending.removeAll()
        pendingPings.removeAll()
        state.status = .connected
        state.connectedAt = Date()
        state.activeDirection = nil
        state.error = nil
        state.endpoint = endpoint(of: target)
        state.mode = target.mode
        state.reconnectAttempt = 0

        logStore.systemLog(
            sessionId: sessionId,
            text: "链路握手完成 · \(target.mode.overline) · \(endpoint(of: target))"
        )
        settingsStore.update { settings in
            settings.linkMode = target.mode
            settings.robotIp = target.ip
            settings.robotPort = target.port
        }
        startHeartbeat()
        emit(waitingForReconnect ? "自动重连成功，链路恢复" : "链路已建立 · \(target.mode.label)", tone: .good)
        waitingForReconnect = false
    }

    private func handle(line: String) {
        guard let frame = RobotProtocol.parse(line) else { return }
        switch frame {
        case let .ack(seq, _):
            switch RobotProtocol.ackStatus(frame) {
            case .pong:
                if let sentAt = pendingPings.removeValue(forKey: seq) {
                    state.latencyMs = Int(Date().timeIntervalSince(sentAt) * 1000)
                    state.lastAckAt = Date()
                }
            case .ok:
                complete(seq: seq, status: .acked, response: line)
            case .error:
                complete(seq: seq, status: .error, response: line)
                emit("机器人拒绝了一条指令", tone: .warn)
            case .none:
                break
            }
        case let .telemetry(telemetry):
            state.telemetry = telemetry
        case let .error(code, message):
            logStore.systemLog(
                sessionId: sessionId,
                text: "机器人错误 \(code)",
                status: .error,
                response: message
            )
            emit("机器人告警：\(message)", tone: .danger)
        case let .unknown(raw):
            logStore.systemLog(sessionId: sessionId, text: "收到未解析帧", response: raw)
        }
    }

    private func complete(seq: Int, status: LogStatus, response: String) {
        guard let entry = pending.removeValue(forKey: seq) else { return }
        let latency = Int(Date().timeIntervalSince(entry.sentAt) * 1000)
        logStore.resolve(id: entry.logId, status: status, response: response, latencyMs: latency)
        if status == .acked {
            state.latencyMs = latency
            state.lastAckAt = Date()
            ackAt = Date()
        }
    }

    // MARK: 内部：心跳 / 断开 / 重连

    private func startHeartbeat() {
        heartbeat?.cancel()
        heartbeat = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(LinkTiming.heartbeat * 1_000_000_000))
                guard let self else { return }
                await MainActor.run {
                    guard self.state.isConnected, let transport = self.transport else { return }
                    let seq = self.nextSequence()
                    self.pendingPings[seq] = Date()
                    Task {
                        do {
                            try await transport.send(RobotProtocol.pingFrame(seq: seq))
                        } catch {
                            await MainActor.run {
                                if !self.manualClose {
                                    self.handleUnexpectedDisconnect(
                                        reason: "心跳发送失败：\(error.localizedDescription)",
                                        generation: self.generation
                                    )
                                }
                            }
                        }
                    }
                    if self.pendingPings.count > 4, let oldest = self.pendingPings.keys.min() {
                        self.pendingPings.removeValue(forKey: oldest)
                    }
                }
            }
        }
    }

    private func handleUnexpectedDisconnect(reason: String, generation myGeneration: Int) {
        guard generation == myGeneration, !manualClose else { return }
        let settings = settingsStore.settings
        generation += 1
        heartbeat?.cancel()
        heartbeat = nil
        watchdog?.cancel()
        watchdog = nil
        transport?.close()
        transport = nil
        state.status = .error
        state.connectedAt = nil
        state.activeDirection = nil
        state.error = reason
        state.latencyMs = nil
        resolvePending(reason: "链路中断")
        finishSession(reason: "链路意外中断：\(reason)", isError: true)
        emit("链路中断：\(reason)", tone: .danger)

        if settings.autoReconnect, let config = lastConfig {
            waitingForReconnect = true
            reconnect?.cancel()
            reconnect = Task { [weak self] in
                self?.emit("2.4 秒后尝试自动重连", tone: .warn)
                try? await Task.sleep(nanoseconds: 2_400_000_000)
                guard let self, !self.manualClose else { return }
                self.connect(config: config, automatic: true)
            }
        }
    }

    private func resolvePending(reason: String) {
        let entries = pending.values
        pending.removeAll()
        pendingPings.removeAll()
        for entry in entries {
            logStore.resolve(id: entry.logId, status: .error, response: reason, latencyMs: nil)
        }
    }

    private func finishSession(reason: String, isError: Bool = false) {
        guard sessionId != 0 else { return }
        let sid = sessionId
        sessionId = 0
        logStore.systemLog(sessionId: sid, text: reason, status: isError ? .error : .info)
    }

    private func closeTransport(resolveReason: String) {
        heartbeat?.cancel()
        heartbeat = nil
        watchdog?.cancel()
        watchdog = nil
        transport?.close()
        transport = nil
        resolvePending(reason: resolveReason)
    }

    private func endpoint(of config: DeviceConfig) -> String {
        switch config.mode {
        case .simulator: return "LOCAL / SIM"
        case .tcp: return "\(config.ip):\(config.port)"
        }
    }

    private func humanError(_ error: Error) -> String {
        if let transportError = error as? TransportError {
            return transportError.errorDescription ?? "网络链路异常"
        }
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain, nsError.code == NSURLErrorTimedOut {
            return "连接超时，请确认手机与机器人处于同一 WiFi"
        }
        return error.localizedDescription
    }
}
