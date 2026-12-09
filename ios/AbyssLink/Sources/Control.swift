import AudioToolbox
import Combine
import CoreMotion
import Foundation
import SwiftUI

// MARK: - 体感

@MainActor
final class TiltSensor: ObservableObject {
    @Published private(set) var reading = TiltReading()

    private let manager = CMMotionManager()
    private var baselineRoll: Double?
    private var baselinePitch: Double?
    private var lastRoll: Double = 0
    private var lastPitch: Double = 0

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    var sensorLabel: String {
        if manager.isDeviceMotionAvailable {
            return manager.isGyroAvailable ? "DEVICE MOTION / FUSED GYRO" : "DEVICE MOTION / ACCEL"
        }
        return "NO MOTION SENSOR"
    }

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 50.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            Task { @MainActor in
                self.ingest(roll: motion.attitude.roll * 180 / .pi, pitch: motion.attitude.pitch * 180 / .pi)
            }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
    }

    func calibrate() {
        baselineRoll = lastRoll
        baselinePitch = lastPitch
        reading = TiltReading(rollDegrees: 0, pitchDegrees: 0, available: isAvailable, calibrated: true)
    }

    func resetReading() {
        reading = TiltReading(available: isAvailable, calibrated: baselineRoll != nil)
    }

    /// 触控姿态演练：没有传感器时也能验证映射曲线。
    func simulate(roll: Double, pitch: Double) {
        reading = TiltReading(rollDegrees: roll, pitchDegrees: pitch, available: isAvailable, calibrated: true)
    }

    private func ingest(roll: Double, pitch: Double) {
        lastRoll = roll
        lastPitch = pitch
        if baselineRoll == nil || baselinePitch == nil {
            baselineRoll = roll
            baselinePitch = pitch
        }
        let relativeRoll = shortest(roll - (baselineRoll ?? 0))
        let relativePitch = shortest(pitch - (baselinePitch ?? 0))
        reading = TiltReading(
            rollDegrees: min(max(relativeRoll, -90), 90),
            pitchDegrees: min(max(relativePitch, -90), 90),
            available: true,
            calibrated: true
        )
    }

    private func shortest(_ value: Double) -> Double {
        var result = value.truncatingRemainder(dividingBy: 360)
        if result > 180 { result -= 360 }
        if result < -180 { result += 360 }
        return result
    }
}

// MARK: - 导航

enum MainTab: String, CaseIterable, Identifiable {
    case drive, trail, crew, profile

    var id: String { rawValue }

    var label: String {
        switch self {
        case .drive: return "驾驶"
        case .trail: return "航迹"
        case .crew: return "编队"
        case .profile: return "我的"
        }
    }

    var glyph: Glyph {
        switch self {
        case .drive: return .compass
        case .trail: return .wave
        case .crew: return .crew
        case .profile: return .face
        }
    }
}

enum AppDetail: String, Identifiable {
    case editProfile, device, preferences, security, storage

    var id: String { rawValue }

    var title: String {
        switch self {
        case .editProfile: return "我的资料"
        case .device: return "设备与链路"
        case .preferences: return "触感与声效"
        case .security: return "隐私与安全"
        case .storage: return "数据与存储"
        }
    }
}

enum ControlMode {
    case manual, gyro

    var label: String {
        switch self {
        case .manual: return "按键"
        case .gyro: return "体感"
        }
    }
}

// MARK: - 应用状态

@MainActor
final class AppState: ObservableObject {
    let auth: AuthStore
    let settings: SettingsStore
    let logs: LogStore
    let link: RobotLink
    let tilt: TiltSensor

    @Published var tab: MainTab = .drive
    @Published var detail: AppDetail?
    @Published var controlMode: ControlMode = .manual
    @Published var toast: RobotNotice?
    @Published var crewMembers: [CrewMemberDraft]
    /// 按压状态集中在这里：View 每秒重绘，放在 @State 里会和续租任务脱节。
    @Published private(set) var pressedDirection: Direction?

    private let crewStore = CrewStore()
    private var renewTask: Task<Void, Never>?
    private var endPressTask: Task<Void, Never>?

    private var cancellables = Set<AnyCancellable>()
    private var lastGyroDirection: Direction?
    private var lastGyroDispatch = Date.distantPast

    init() {
        auth = AuthStore()
        settings = SettingsStore()
        logs = LogStore()
        crewMembers = CrewStore().load()
        link = RobotLink(logStore: logs, settingsStore: settings)
        tilt = TiltSensor()

        tilt.$reading
            .sink { [weak self] reading in
                guard let self else { return }
                Task { @MainActor in self.applyTilt(reading) }
            }
            .store(in: &cancellables)

        link.$notice
            .compactMap { $0 }
            .sink { [weak self] notice in
                Task { @MainActor in
                    guard let self else { return }
                    self.toast = notice
                    if self.settings.settings.hapticsEnabled {
                        switch notice.tone {
                        case .good: Haptics.success()
                        case .warn, .danger: Haptics.heavy()
                        case .neutral: Haptics.light()
                        }
                    }
                }
            }
            .store(in: &cancellables)

        link.$ackAt
            .compactMap { $0 }
            .sink { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.settings.settings.soundEnabled else { return }
                    SoundPlayer.shared.beep()
                }
            }
            .store(in: &cancellables)
    }

    // MARK: 控制

    /// 按下方向键：立刻下发 MOVE，并每 0.5 秒续租一次看门狗。
    func beginPress(_ direction: Direction) {
        endPressTask?.cancel()
        endPressTask = nil

        if !link.state.isConnected {
            if link.state.status == .disconnected || link.state.status == .error {
                link.connect()
                link.emit("正在建立链路，请稍候再按", tone: .warn)
            }
            return
        }
        guard pressedDirection != direction else { return }

        pressedDirection = direction
        if settings.settings.hapticsEnabled { Haptics.light() }
        _ = link.press(direction)
        startRenewing(direction)
    }

    /// 松手：先等 240ms，避免滚动/抖动导致的手势 end-begin 抖动打断运动。
    func endPress() {
        guard pressedDirection != nil else { return }
        renewTask?.cancel()
        renewTask = nil
        endPressTask?.cancel()
        endPressTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 240_000_000)
            if Task.isCancelled { return }
            await MainActor.run {
                guard let self else { return }
                self.pressedDirection = nil
                self.link.release()
            }
        }
    }

    private func startRenewing(_ direction: Direction) {
        renewTask?.cancel()
        renewTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                if Task.isCancelled { return }
                await MainActor.run {
                    guard let self, self.pressedDirection == direction else { return }
                    self.link.renewHold()
                }
            }
        }
    }

    func setControlMode(_ mode: ControlMode) {
        guard controlMode != mode else { return }
        if mode == .gyro {
            link.release()
            controlMode = .gyro
            lastGyroDirection = nil
            lastGyroDispatch = .distantPast
            if tilt.isAvailable {
                tilt.start()
                link.emit("体感接管已开启，回正即停", tone: .good)
            } else {
                link.emit("未检测到运动传感器，可使用触控姿态演练", tone: .warn)
            }
        } else {
            tilt.stop()
            link.release()
            controlMode = .manual
            lastGyroDirection = nil
        }
    }

    func calibrateGyro() {
        guard tilt.isAvailable else {
            link.emit("本机没有可校准的运动传感器", tone: .warn)
            return
        }
        tilt.calibrate()
        link.release()
        link.emit("姿态基线已归中", tone: .good)
    }

    func simulateTilt(roll: Double, pitch: Double) {
        guard controlMode == .gyro else { return }
        tilt.simulate(roll: roll, pitch: pitch)
    }

    func stopSimulatedTilt() {
        guard controlMode == .gyro else { return }
        tilt.resetReading()
        if lastGyroDirection != nil {
            link.steer(nil, speedPercent: 0)
            lastGyroDirection = nil
        }
    }

    func onDriveDisappear() {
        link.release()
        if controlMode == .gyro {
            tilt.stop()
            controlMode = .manual
            lastGyroDirection = nil
        }
    }

    func onAppBackground() {
        link.pauseMotion()
        if controlMode == .gyro {
            tilt.stop()
            controlMode = .manual
            lastGyroDirection = nil
        }
    }

    func logout() {
        link.disconnect()
        tilt.stop()
        auth.logout()
        tab = .drive
        detail = nil
    }

    func open(_ detail: AppDetail) {
        self.detail = detail
    }

    func closeDetail() {
        detail = nil
    }

    func updateCrew(_ members: [CrewMemberDraft]) {
        crewMembers = members
        crewStore.save(members)
    }

    func resetCrew() {
        updateCrew(CrewDefaults.members)
    }

    func select(_ tab: MainTab) {
        self.tab = tab
        detail = nil
    }

    private func applyTilt(_ reading: TiltReading) {
        guard controlMode == .gyro, reading.available else { return }
        let settings = settings.settings
        let command = TiltMapper.map(
            rollDegrees: reading.rollDegrees,
            pitchDegrees: reading.pitchDegrees,
            sensitivity: settings.gyroSensitivity,
            invertPitch: settings.invertGyroPitch
        )
        let now = Date()
        if command.direction != lastGyroDirection || now.timeIntervalSince(lastGyroDispatch) >= 0.09 {
            if let direction = command.direction {
                link.steer(direction, speedPercent: command.speedPercent)
            } else if lastGyroDirection != nil {
                link.steer(nil, speedPercent: 0)
            }
            lastGyroDirection = command.direction
            lastGyroDispatch = now
        }
    }
}

// MARK: - 提示音

final class SoundPlayer {
    static let shared = SoundPlayer()
    private var lastPlayed = Date.distantPast

    func beep() {
        let now = Date()
        guard now.timeIntervalSince(lastPlayed) > 0.08 else { return }
        lastPlayed = now
        AudioServicesPlaySystemSound(1104)
    }
}
