import Foundation
import UIKit

// MARK: - 文件位置

enum Storage {
    static var root: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("AbyssLink", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func file(_ name: String) -> URL { root.appendingPathComponent(name) }
}

// MARK: - 编队

struct CrewMemberDraft: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var role: String
    var status: String
}

enum CrewDefaults {
    static let members: [CrewMemberDraft] = [
        CrewMemberDraft(id: "self", name: "", role: "App / 交互 / 链路", status: "ON DECK"),
        CrewMemberDraft(id: "m2", name: "阿潜", role: "嵌入式 / STM32", status: "BUILDING"),
        CrewMemberDraft(id: "m3", name: "小满", role: "结构 / 硬件 / 装配", status: "STANDBY"),
    ]
}

final class CrewStore {
    private let url = Storage.file("crew.json")

    func load() -> [CrewMemberDraft] {
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([CrewMemberDraft].self, from: data),
              decoded.count == CrewDefaults.members.count else {
            return CrewDefaults.members
        }
        return decoded
    }

    func save(_ members: [CrewMemberDraft]) {
        if let data = try? JSONEncoder().encode(members) {
            try? data.write(to: url, options: .atomic)
        }
    }
}

// MARK: - 设置

final class SettingsStore: ObservableObject {
    @Published private(set) var settings: AppSettings

    private let url = Storage.file("settings.json")

    init() {
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            settings = decoded
        } else {
            settings = AppSettings()
        }
    }

    func update(_ mutate: (inout AppSettings) -> Void) {
        var next = settings
        mutate(&next)
        settings = next
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(settings) {
            try? data.write(to: url, options: .atomic)
        }
    }
}

// MARK: - 航迹

final class LogStore: ObservableObject {
    @Published private(set) var logs: [CommandLog] = []

    private let url = Storage.file("logs.json")
    private var nextId: Int = 1
    private let maxItems = 500

    init() {
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([CommandLog].self, from: data) {
            logs = decoded
            nextId = (decoded.map(\.id).max() ?? 0) + 1
        }
    }

    @discardableResult
    func record(_ log: CommandLog) -> CommandLog {
        var saved = log
        saved.id = nextId
        nextId += 1
        logs.insert(saved, at: 0)
        if logs.count > maxItems { logs.removeLast(logs.count - maxItems) }
        persist()
        return saved
    }

    func resolve(id: Int, status: LogStatus, response: String?, latencyMs: Int?) {
        guard let index = logs.firstIndex(where: { $0.id == id }) else { return }
        logs[index].status = status
        logs[index].response = response
        logs[index].latencyMs = latencyMs
        persist()
    }

    @discardableResult
    func systemLog(sessionId: Int, text: String, status: LogStatus = .info, response: String? = nil) -> CommandLog {
        record(CommandLog(
            sessionId: sessionId,
            kind: status == .error ? .error : .system,
            command: text,
            response: response,
            status: status
        ))
    }

    func clear() {
        logs = []
        persist()
    }

    func exportJSON() -> String {
        let iso = ISO8601DateFormatter()
        var rows: [String] = []
        for log in logs {
            let payload: [String: Any] = [
                "time": iso.string(from: Date(timeIntervalSince1970: log.at / 1000)),
                "sessionId": log.sessionId,
                "seq": log.seq,
                "kind": log.kind.rawValue,
                "direction": log.direction?.rawValue ?? "",
                "speed": log.speed,
                "frame": log.command,
                "response": log.response ?? "",
                "status": log.status.rawValue,
                "latencyMs": log.latencyMs ?? -1,
            ]
            if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
               let text = String(data: data, encoding: .utf8) {
                rows.append(text)
            }
        }
        let payload: [String: Any] = [
            "app": "池鱼潜航 / AbyssLink",
            "version": "1.0.0",
            "exportedAt": iso.string(from: Date()),
            "protocol": "ABYSS-LINK/1 · line-delimited pipe frames",
            "count": rows.count,
        ]
        let head = (try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return head + "\n\n[\n" + rows.joined(separator: ",\n") + "\n]\n"
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(logs) {
            try? data.write(to: url, options: .atomic)
        }
    }
}

// MARK: - 头像

enum AvatarStore {
    static func save(image: UIImage, userId: Int) -> String? {
        guard let data = downscale(image, to: 512).jpegData(compressionQuality: 0.9) else { return nil }
        let url = Storage.file("avatar-\(userId).jpg")
        do {
            try data.write(to: url, options: .atomic)
            return url.lastPathComponent
        } catch {
            return nil
        }
    }

    static func url(for path: String?) -> URL? {
        guard let path, !path.isEmpty else { return nil }
        let url = Storage.file(path)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    static func delete(path: String?) {
        guard let path, !path.isEmpty else { return }
        try? FileManager.default.removeItem(at: Storage.file(path))
    }

    private static func downscale(_ image: UIImage, to side: CGFloat) -> UIImage {
        let size = image.size
        let scale = min(side / max(size.width, 1), side / max(size.height, 1))
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}

// MARK: - 账号与会话

@MainActor
final class AuthStore: ObservableObject {
    @Published private(set) var currentUser: User?
    @Published private(set) var isReady = false

    private struct StoredAccount: Codable {
        var user: User
        var passwordHash: String
        var salt: String
    }

    private struct Challenge {
        var code: String
        var destination: String
        var expiresAt: Date
        var attempts: Int
    }

    private let url = Storage.file("accounts.json")
    private let sessionKey = "abyss.currentAccount"
    private var accounts: [String: StoredAccount] = [:]
    private var challenges: [String: Challenge] = [:]

    init() {
        load()
        if let account = UserDefaults.standard.string(forKey: sessionKey) {
            currentUser = accounts[account.lowercased()]?.user
        }
        isReady = true
    }

    // MARK: 验证码

    func requestLoginCode(account: String) -> (ticket: VerificationTicket?, message: String?) {
        let clean = account.trimmingCharacters(in: .whitespaces)
        if let error = Validators.account(clean) { return (nil, error) }
        guard let stored = accounts[clean.lowercased()] else {
            return (nil, "未找到该操作员编号，请先注册")
        }
        let ticket = issueChallenge(key: "LOGIN:\(clean.lowercased())", destination: stored.user.email)
        return (ticket, nil)
    }

    func requestRegistrationCode(
        account: String,
        password: String,
        confirmPassword: String,
        phone: String,
        email: String
    ) -> (ticket: VerificationTicket?, message: String?) {
        if let error = validateRegistration(
            account: account,
            password: password,
            confirmPassword: confirmPassword,
            phone: phone,
            email: email
        ) { return (nil, error) }
        let clean = account.trimmingCharacters(in: .whitespaces)
        if accounts[clean.lowercased()] != nil { return (nil, "这个操作员编号已被占用") }
        let normalizedPhone = Validators.normalizePhone(phone)
        if accounts.values.contains(where: { $0.user.phone == normalizedPhone }) {
            return (nil, "该手机号已登记")
        }
        let cleanEmail = email.trimmingCharacters(in: .whitespaces)
        if accounts.values.contains(where: { $0.user.email.lowercased() == cleanEmail.lowercased() }) {
            return (nil, "该邮箱已登记")
        }
        let ticket = issueChallenge(key: "REGISTER:\(clean.lowercased())", destination: cleanEmail)
        return (ticket, nil)
    }

    // MARK: 登录 / 注册

    func login(account: String, password: String, code: String) async -> AuthOutcome {
        let clean = account.trimmingCharacters(in: .whitespaces)
        if let error = Validators.account(clean) { return AuthOutcome(user: nil, message: error, field: .account) }
        if password.isEmpty { return AuthOutcome(user: nil, message: "请输入访问密钥", field: .password) }
        if let error = Validators.code(code) { return AuthOutcome(user: nil, message: error, field: .code) }
        guard let stored = accounts[clean.lowercased()] else {
            return AuthOutcome(user: nil, message: "操作员编号或访问密钥不正确", field: .account)
        }
        let hash = stored.passwordHash
        let salt = stored.salt
        let matched = await Task.detached(priority: .userInitiated) {
            PasswordHasher.verify(password: password, expectedHash: hash, salt: salt)
        }.value
        guard matched else {
            return AuthOutcome(user: nil, message: "操作员编号或访问密钥不正确", field: .password)
        }
        if let error = verifyChallenge(key: "LOGIN:\(clean.lowercased())", code: code) {
            return AuthOutcome(user: nil, message: error, field: .code)
        }
        currentUser = stored.user
        UserDefaults.standard.set(clean.lowercased(), forKey: sessionKey)
        return AuthOutcome(user: stored.user, message: nil, field: nil)
    }

    func register(
        account: String,
        password: String,
        confirmPassword: String,
        phone: String,
        email: String,
        nickname: String,
        code: String
    ) async -> AuthOutcome {
        if let error = validateRegistration(
            account: account,
            password: password,
            confirmPassword: confirmPassword,
            phone: phone,
            email: email
        ) { return AuthOutcome(user: nil, message: error, field: .account) }
        if let error = Validators.code(code) { return AuthOutcome(user: nil, message: error, field: .code) }
        if let error = Validators.nickname(nickname) { return AuthOutcome(user: nil, message: error, field: .nickname) }
        let clean = account.trimmingCharacters(in: .whitespaces)
        if accounts[clean.lowercased()] != nil {
            return AuthOutcome(user: nil, message: "这个操作员编号已被占用", field: .account)
        }
        if let error = verifyChallenge(key: "REGISTER:\(clean.lowercased())", code: code) {
            return AuthOutcome(user: nil, message: error, field: .code)
        }
        let salt = PasswordHasher.newSalt()
        let hash = await Task.detached(priority: .userInitiated) {
            PasswordHasher.hash(password: password, salt: salt)
        }.value
        let user = User(
            id: (accounts.values.map(\.user.id).max() ?? 1) + 1,
            account: clean,
            nickname: nickname.trimmingCharacters(in: .whitespaces),
            phone: Validators.normalizePhone(phone),
            email: email.trimmingCharacters(in: .whitespaces),
            handle: "@\(clean.lowercased())",
            groupName: "池鱼实验室",
            teamNo: "智能243 · 07组",
            role: "App / 交互 / 链路",
            avatarPath: nil,
            createdAt: Date().timeIntervalSince1970 * 1000
        )
        accounts[clean.lowercased()] = StoredAccount(user: user, passwordHash: hash, salt: salt)
        persist()
        currentUser = user
        UserDefaults.standard.set(clean.lowercased(), forKey: sessionKey)
        return AuthOutcome(user: user, message: nil, field: nil)
    }

    // MARK: 资料

    func updateProfile(
        nickname: String,
        phone: String,
        email: String,
        handle: String,
        groupName: String,
        teamNo: String,
        role: String
    ) -> OperationResult {
        guard var user = currentUser, let key = accountKey(for: user) else {
            return OperationResult(isSuccess: false, message: "登录态已失效", user: nil)
        }
        if let error = Validators.nickname(nickname) { return OperationResult(isSuccess: false, message: error, user: nil) }
        if let error = Validators.phone(phone) { return OperationResult(isSuccess: false, message: error, user: nil) }
        if let error = Validators.email(email) { return OperationResult(isSuccess: false, message: error, user: nil) }
        if let error = Validators.handle(handle) { return OperationResult(isSuccess: false, message: error, user: nil) }
        if let error = Validators.groupName(groupName) { return OperationResult(isSuccess: false, message: error, user: nil) }

        user.nickname = nickname.trimmingCharacters(in: .whitespaces)
        user.phone = Validators.normalizePhone(phone)
        user.email = email.trimmingCharacters(in: .whitespaces)
        user.handle = handle.trimmingCharacters(in: .whitespaces)
        user.groupName = groupName.trimmingCharacters(in: .whitespaces)
        user.teamNo = teamNo.trimmingCharacters(in: .whitespaces)
        user.role = role.trimmingCharacters(in: .whitespaces)
        accounts[key]?.user = user
        persist()
        currentUser = user
        return OperationResult(isSuccess: true, message: "资料已更新", user: user)
    }

    func updateAvatar(path: String?) -> OperationResult {
        guard var user = currentUser, let key = accountKey(for: user) else {
            return OperationResult(isSuccess: false, message: "登录态已失效", user: nil)
        }
        let previous = user.avatarPath
        user.avatarPath = path
        accounts[key]?.user = user
        persist()
        currentUser = user
        if previous != path { AvatarStore.delete(path: previous) }
        return OperationResult(isSuccess: true, message: path == nil ? "已恢复默认线稿头像" : "头像已更新", user: user)
    }

    func changePassword(oldPassword: String, newPassword: String, confirmPassword: String) async -> OperationResult {
        guard let user = currentUser, let key = accountKey(for: user), let stored = accounts[key] else {
            return OperationResult(isSuccess: false, message: "登录态已失效", user: nil)
        }
        if oldPassword.isEmpty { return OperationResult(isSuccess: false, message: "请输入当前访问密钥", user: nil) }
        if let error = Validators.password(newPassword) { return OperationResult(isSuccess: false, message: error, user: nil) }
        if let error = Validators.confirmPassword(newPassword, confirmPassword) {
            return OperationResult(isSuccess: false, message: error, user: nil)
        }
        if newPassword == oldPassword { return OperationResult(isSuccess: false, message: "新密钥不能与当前相同", user: nil) }
        let hash = stored.passwordHash
        let salt = stored.salt
        let matched = await Task.detached(priority: .userInitiated) {
            PasswordHasher.verify(password: oldPassword, expectedHash: hash, salt: salt)
        }.value
        guard matched else {
            return OperationResult(isSuccess: false, message: "当前访问密钥不正确", user: nil)
        }
        let newSalt = PasswordHasher.newSalt()
        let newHash = await Task.detached(priority: .userInitiated) {
            PasswordHasher.hash(password: newPassword, salt: newSalt)
        }.value
        accounts[key]?.salt = newSalt
        accounts[key]?.passwordHash = newHash
        persist()
        return OperationResult(isSuccess: true, message: "访问密钥已更换", user: user)
    }

    func logout() {
        currentUser = nil
        UserDefaults.standard.removeObject(forKey: sessionKey)
    }

    // MARK: 内部

    private func accountKey(for user: User) -> String? {
        accounts.keys.first { accounts[$0]?.user.id == user.id }
    }

    private func issueChallenge(key: String, destination: String) -> VerificationTicket {
        let code = PasswordHasher.randomCode()
        let expires = Date().addingTimeInterval(300)
        challenges[key] = Challenge(code: code, destination: destination, expiresAt: expires, attempts: 0)
        return VerificationTicket(destination: destination, code: code, expiresAt: expires.timeIntervalSince1970 * 1000)
    }

    private func verifyChallenge(key: String, code: String) -> String? {
        guard var challenge = challenges[key] else {
            return "验证码已失效，请重新获取"
        }
        if Date() > challenge.expiresAt {
            challenges.removeValue(forKey: key)
            return "验证码已过期，请重新获取"
        }
        if challenge.attempts >= 5 {
            challenges.removeValue(forKey: key)
            return "验证码尝试次数过多，请重新获取"
        }
        if challenge.code != code {
            challenge.attempts += 1
            challenges[key] = challenge
            return "验证码不正确，还可尝试 \(5 - challenge.attempts) 次"
        }
        challenges.removeValue(forKey: key)
        return nil
    }

    private func validateRegistration(
        account: String,
        password: String,
        confirmPassword: String,
        phone: String,
        email: String
    ) -> String? {
        Validators.account(account)
            ?? Validators.password(password)
            ?? Validators.confirmPassword(password, confirmPassword)
            ?? Validators.phone(phone)
            ?? Validators.email(email)
    }

    private func load() {
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: StoredAccount].self, from: data) else {
            seedDemoAccount()
            return
        }
        accounts = decoded
    }

    /// 首次启动写入演示账号 yuyu / 123456（摘要与 Android 端 PBKDF2 参数一致）。
    private func seedDemoAccount() {
        let salt = "n1Cobm/RFA2cFSQEB+iVOQ=="
        let user = User(
            id: 1,
            account: "yuyu",
            nickname: "困困了鱼",
            phone: "13800138000",
            email: "yuyu@abyss.local",
            handle: "@Xsq344567",
            groupName: "池鱼实验室",
            teamNo: "智能243 · 07组",
            role: "App / 交互 / 链路",
            avatarPath: nil,
            createdAt: Date().timeIntervalSince1970 * 1000
        )
        let hash = PasswordHasher.hash(password: "123456", salt: salt)
        accounts["yuyu"] = StoredAccount(user: user, passwordHash: hash, salt: salt)
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(accounts) {
            try? data.write(to: url, options: .atomic)
        }
    }
}
