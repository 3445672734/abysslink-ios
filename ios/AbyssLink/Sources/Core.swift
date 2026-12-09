import CryptoKit
import Foundation
import Security

// MARK: - 方向与链路

enum Direction: String, CaseIterable, Codable {
    case forward = "F"
    case backward = "B"
    case left = "L"
    case right = "R"

    var label: String {
        switch self {
        case .forward: return "前进"
        case .backward: return "后退"
        case .left: return "左转"
        case .right: return "右转"
        }
    }

    var shortLabel: String {
        switch self {
        case .forward: return "前"
        case .backward: return "后"
        case .left: return "左"
        case .right: return "右"
        }
    }
}

enum LinkMode: String, Codable {
    case simulator
    case tcp

    var label: String {
        switch self {
        case .simulator: return "仿真链路"
        case .tcp: return "真机 WiFi"
        }
    }

    var overline: String {
        switch self {
        case .simulator: return "LOCAL LOOP"
        case .tcp: return "TCP SOCKET"
        }
    }
}

enum LinkStatus: String, Codable {
    case disconnected
    case connecting
    case connected
    case error
}

struct Telemetry: Codable, Equatable {
    var batteryPercent: Int = 0
    var temperatureC: Double = 0
    var rssiDbm: Int = 0
    var obstacleCm: Int = 0
    var speedPercent: Int = 0
    var receivedAt: TimeInterval = 0
}

enum NoticeTone {
    case neutral, good, warn, danger
}

struct RobotNotice: Identifiable {
    let id = UUID()
    let message: String
    let tone: NoticeTone
    let at = Date()
}

struct RobotLinkState {
    var status: LinkStatus = .disconnected
    var mode: LinkMode = .simulator
    var endpoint: String = "LOCAL / SIM"
    var connectedAt: Date?
    var error: String?
    var activeDirection: Direction?
    var speedPercent: Int = 60
    var telemetry: Telemetry?
    var lastAckAt: Date?
    var latencyMs: Int?
    var sequence: Int = 0
    var reconnectAttempt: Int = 0

    var isConnected: Bool { status == .connected }
}

// MARK: - 账号

struct User: Codable, Equatable, Identifiable {
    var id: Int
    var account: String
    var nickname: String
    var phone: String
    var email: String
    var handle: String
    var groupName: String
    var teamNo: String
    var role: String
    var avatarPath: String?
    var createdAt: TimeInterval

    var maskedPhone: String {
        guard phone.count >= 11 else { return phone }
        return "\(phone.prefix(3))****\(phone.suffix(4))"
    }

    var initials: String {
        if let first = nickname.first { return String(first) }
        return account.prefix(1).uppercased()
    }
}

struct UserAccount {
    var user: User
    var passwordHash: String
    var salt: String
}

// MARK: - 航迹

enum LogKind: String, Codable {
    case command = "COMMAND"
    case system = "SYSTEM"
    case error = "ERROR"
}

enum LogStatus: String, Codable {
    case pending = "PENDING"
    case acked = "ACKED"
    case timeout = "TIMEOUT"
    case error = "ERROR"
    case info = "INFO"
}

struct CommandLog: Codable, Identifiable, Equatable {
    var id: Int = 0
    var sessionId: Int = 0
    var seq: Int = 0
    var at: TimeInterval = Date().timeIntervalSince1970 * 1000
    var kind: LogKind = .command
    var direction: Direction?
    var speed: Int = 0
    var command: String
    var response: String?
    var status: LogStatus = .pending
    var latencyMs: Int?

    var isCommand: Bool { kind == .command }
}

// MARK: - 设置

struct AppSettings: Codable {
    var robotIp: String = "192.168.4.1"
    var robotPort: Int = 8080
    var linkMode: LinkMode = .simulator
    var hapticsEnabled: Bool = true
    var soundEnabled: Bool = true
    var autoReconnect: Bool = true
    var keepScreenOn: Bool = true
    var gyroSensitivity: Double = 0.55
    var invertGyroPitch: Bool = false

    var endpointLabel: String {
        switch linkMode {
        case .simulator: return "SIM / 回环仿真"
        case .tcp: return "\(robotIp):\(robotPort)"
        }
    }
}

struct DeviceConfig {
    var mode: LinkMode
    var ip: String
    var port: Int
}

struct TiltReading {
    var rollDegrees: Double = 0
    var pitchDegrees: Double = 0
    var available: Bool = false
    var calibrated: Bool = false
}

struct TiltCommand {
    var direction: Direction?
    var speedPercent: Int
}

struct OperationResult {
    var isSuccess: Bool
    var message: String?
    var user: User?
}

enum AuthField {
    case account, password, confirmPassword, phone, email, nickname, code
}

struct AuthOutcome {
    var user: User?
    var message: String?
    var field: AuthField?
    var isSuccess: Bool { user != nil }
}

struct VerificationTicket {
    var destination: String
    var code: String
    var expiresAt: TimeInterval
}

// MARK: - 校验

enum Validators {
    private static let accountRegex = try! NSRegularExpression(pattern: "^[A-Za-z][A-Za-z0-9_]{2,19}$")
    private static let phoneRegex = try! NSRegularExpression(pattern: "^(?:\\+?86)?1[3-9]\\d{9}$")
    private static let emailRegex = try! NSRegularExpression(pattern: "^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}$")
    private static let handleRegex = try! NSRegularExpression(pattern: "^@[A-Za-z0-9_]+$")

    private static func matches(_ regex: NSRegularExpression, _ value: String) -> Bool {
        regex.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)) != nil
    }

    static func account(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return "操作员编号不能为空" }
        if trimmed.count < 3 { return "操作员编号至少 3 位" }
        if trimmed.count > 20 { return "操作员编号最多 20 位" }
        if !matches(accountRegex, trimmed) { return "需以字母开头，仅可使用字母、数字或下划线" }
        return nil
    }

    static func password(_ value: String) -> String? {
        if value.isEmpty { return "访问密钥不能为空" }
        if value.count < 6 { return "访问密钥至少 6 位" }
        if value.count > 32 { return "访问密钥最多 32 位" }
        if value.contains(where: { $0.isWhitespace }) { return "访问密钥不能包含空格" }
        return nil
    }

    static func confirmPassword(_ password: String, _ confirm: String) -> String? {
        if confirm.isEmpty { return "请再次输入访问密钥" }
        if password != confirm { return "两次输入的访问密钥不一致" }
        return nil
    }

    static func phone(_ value: String) -> String? {
        let compact = value.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "")
        if compact.isEmpty { return "手机号不能为空" }
        if !matches(phoneRegex, compact) { return "请输入有效的中国大陆手机号" }
        return nil
    }

    static func email(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return "邮箱不能为空" }
        if trimmed.count > 80 { return "邮箱地址过长" }
        if !matches(emailRegex, trimmed) { return "邮箱格式不正确" }
        return nil
    }

    static func code(_ value: String) -> String? {
        if value.count != 6 { return "请输入完整的 6 位验证码" }
        if value.contains(where: { !$0.isNumber }) { return "验证码只能包含数字" }
        return nil
    }

    static func nickname(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return "显示名不能为空" }
        if trimmed.count > 16 { return "显示名最多 16 个字符" }
        return nil
    }

    static func handle(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return "个人标识不能为空" }
        if !trimmed.hasPrefix("@") { return "个人标识需以 @ 开头" }
        if trimmed.count < 3 || trimmed.count > 24 { return "个人标识长度应为 2–23 位（不含 @）" }
        if !matches(handleRegex, trimmed) { return "个人标识仅支持字母、数字和下划线" }
        return nil
    }

    static func groupName(_ value: String) -> String? {
        if value.trimmingCharacters(in: .whitespaces).isEmpty { return "编队名不能为空" }
        if value.trimmingCharacters(in: .whitespaces).count > 20 { return "编队名最多 20 个字符" }
        return nil
    }

    static func normalizePhone(_ value: String) -> String {
        var compact = value.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "")
        if compact.hasPrefix("+86") { compact.removeFirst(3) }
        else if compact.hasPrefix("86") { compact.removeFirst(2) }
        return String(compact.suffix(11))
    }

    static func maskDestination(_ value: String) -> String {
        if value.contains("@") {
            guard let at = value.firstIndex(of: "@"), at != value.startIndex else { return "•••@•••" }
            let name = String(value[value.startIndex..<at])
            let domain = String(value[at...])
            let visible = name.count <= 2 ? String(name.prefix(1)) : String(name.prefix(2))
            return "\(visible)•••\(domain)"
        }
        let normalized = normalizePhone(value)
        if normalized.count == 11 {
            return "\(normalized.prefix(3)) **** \(normalized.suffix(4))"
        }
        return "\(value.prefix(3))•••"
    }
}

// MARK: - 密码摘要（与 Android 端 PBKDF2WithHmacSHA256 / 120000 次 / 256 bit 对齐）

enum PasswordHasher {
    static let iterations = 120_000
    static let keyLength = 32
    static let saltLength = 16

    static func newSalt() -> String {
        var bytes = [UInt8](repeating: 0, count: saltLength)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
    }

    static func hash(password: String, salt: String) -> String {
        guard let saltData = Data(base64Encoded: salt) else { return "" }
        let key = derive(password: Data(password.utf8), salt: saltData, iterations: iterations, keyLength: keyLength)
        return key.base64EncodedString()
    }

    static func verify(password: String, expectedHash: String, salt: String) -> Bool {
        let candidate = hash(password: password, salt: salt)
        guard let a = Data(base64Encoded: candidate), let b = Data(base64Encoded: expectedHash) else { return false }
        return a == b
    }

    /// PBKDF2-HMAC-SHA256，纯 CryptoKit 实现，避免依赖 CommonCrypto 模块映射。
    static func derive(password: Data, salt: Data, iterations: Int, keyLength: Int) -> Data {
        let symmetricKey = SymmetricKey(data: password)
        var derived = Data()
        var blockIndex: UInt32 = 1
        while derived.count < keyLength {
            var blockSalt = salt
            blockSalt.append(contentsOf: [
                UInt8((blockIndex >> 24) & 0xff),
                UInt8((blockIndex >> 16) & 0xff),
                UInt8((blockIndex >> 8) & 0xff),
                UInt8(blockIndex & 0xff),
            ])
            var u = Data(HMAC<SHA256>.authenticationCode(for: blockSalt, using: symmetricKey))
            var t = u
            if iterations > 1 {
                for _ in 1..<iterations {
                    u = Data(HMAC<SHA256>.authenticationCode(for: u, using: symmetricKey))
                    for index in 0..<t.count { t[index] ^= u[index] }
                }
            }
            derived.append(t)
            blockIndex += 1
        }
        return derived.prefix(keyLength)
    }

    static func randomCode() -> String {
        String(format: "%06d", Int.random(in: 0...999_999))
    }
}

// MARK: - ABYSS-LINK/1 协议

enum RobotProtocol {
    enum Frame {
        case ack(seq: Int, status: String)
        case telemetry(Telemetry)
        case error(code: String, message: String)
        case unknown(String)
    }

    enum AckStatus {
        case ok, pong, error
    }

    static func moveFrame(seq: Int, direction: Direction, speed: Int) -> String {
        "MOVE|\(seq)|\(direction.rawValue)|\(min(max(speed, 0), 100))"
    }

    static func stopFrame(seq: Int) -> String { "STOP|\(seq)" }

    static func pingFrame(seq: Int, at millis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) -> String {
        "PING|\(seq)|\(millis)"
    }

    static func parse(_ rawLine: String) -> Frame? {
        let raw = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.isEmpty { return nil }
        let parts = raw.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard let head = parts.first?.uppercased() else { return nil }
        switch head {
        case "ACK":
            guard parts.count >= 2, let seq = Int(parts[1]) else { return .unknown(raw) }
            let status = parts.count >= 3 && !parts[2].isEmpty ? parts[2] : "OK"
            return .ack(seq: seq, status: status)
        case "TLM":
            guard parts.count >= 6,
                  let battery = Int(parts[1]),
                  let tempTenths = Int(parts[2]),
                  let rssi = Int(parts[3]),
                  let obstacle = Int(parts[4]),
                  let speed = Int(parts[5]) else { return .unknown(raw) }
            return .telemetry(Telemetry(
                batteryPercent: min(max(battery, 0), 100),
                temperatureC: min(max(Double(tempTenths) / 10, -20), 150),
                rssiDbm: min(max(rssi, -120), 0),
                obstacleCm: min(max(obstacle, 0), 999),
                speedPercent: min(max(speed, 0), 100),
                receivedAt: Date().timeIntervalSince1970 * 1000
            ))
        case "ERR":
            let code = parts.count >= 2 && !parts[1].isEmpty ? parts[1] : "E_UNKNOWN"
            let message = parts.count > 2 ? parts[2...].joined(separator: "|") : "机器人报告未知错误"
            return .error(code: code, message: message)
        default:
            return .unknown(raw)
        }
    }

    static func ackStatus(_ frame: Frame) -> AckStatus? {
        guard case let .ack(_, status) = frame else { return nil }
        switch status.uppercased() {
        case "PONG": return .pong
        case "OK", "ACK", "DONE": return .ok
        default: return .error
        }
    }
}

// MARK: - 体感映射（与 Android 端 TiltMapper 完全一致）

enum TiltMapper {
    static func map(rollDegrees: Double, pitchDegrees: Double, sensitivity: Double, invertPitch: Bool) -> TiltCommand {
        let safeSensitivity = min(max(sensitivity, 0.1), 1.0)
        let deadZone = 12.0 - 8.0 * safeSensitivity
        let maxTilt = 30.0
        let pitch = invertPitch ? -pitchDegrees : pitchDegrees
        let dominantRoll = abs(rollDegrees) >= abs(pitch)
        let magnitude = dominantRoll ? abs(rollDegrees) : abs(pitch)
        var direction: Direction?
        if magnitude >= deadZone {
            if dominantRoll {
                direction = rollDegrees > 0 ? .right : .left
            } else {
                direction = pitch > 0 ? .forward : .backward
            }
        }
        guard let resolved = direction else { return TiltCommand(direction: nil, speedPercent: 0) }
        let normalized = min(max((magnitude - deadZone) / max(maxTilt - deadZone, 1), 0), 1)
        let speed = min(max(Int(24 + normalized * 72), 24), 96)
        return TiltCommand(direction: resolved, speedPercent: speed)
    }
}

// MARK: - 小工具

enum Format {
    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "MM-dd HH:mm:ss"
        return formatter
    }()

    private static let fullFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()

    static func time(_ millis: TimeInterval) -> String {
        timeFormatter.string(from: Date(timeIntervalSince1970: millis / 1000))
    }

    static func fullTime(_ millis: TimeInterval) -> String {
        fullFormatter.string(from: Date(timeIntervalSince1970: millis / 1000))
    }

    static func duration(_ ms: TimeInterval) -> String {
        let totalSeconds = Int(max(ms, 0) / 1000)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 { return String(format: "%d:%02d:%02d", hours, minutes, seconds) }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    static func seconds(_ ms: TimeInterval) -> String {
        String(format: "%.1f s", max(ms, 0) / 1000)
    }
}
