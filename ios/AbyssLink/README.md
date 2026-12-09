# 池鱼潜航 iOS 版 / AbyssLink for iOS

原生 SwiftUI 实现，iOS 17+，零第三方依赖（只用系统框架：SwiftUI / Network / CoreMotion / CryptoKit / PhotosUI）。
与 Android 端共用同一套业务语义：ABYSS-LINK/1 行协议、6 位本地验证码、PBKDF2-SHA256 加盐摘要、2.2 秒安全看门狗、体感映射曲线。

---

## 1. 构建

需要 macOS + Xcode 16 或更新（工程使用 iOS 17 SDK 特性）。

> 想直接要安装包（IPA）：见 [../README-IPA.md](../README-IPA.md)。Windows 上没有 Xcode，出不了 IPA，但仓库里已经放好 GitHub Actions 流水线，推上去点一次就能下载。

### 方式 A：XcodeGen（推荐，一条命令生成工程）

```bash
brew install xcodegen
cd ios/AbyssLink
xcodegen generate
open AbyssLink.xcodeproj
```

在 Xcode 里选中 `AbyssLink` target → Signing & Capabilities → 选择自己的 Team（或勾选 "Automatically manage signing"），然后跑真机 / 模拟器。

### 方式 B：手动建工程（不装 XcodeGen）

1. Xcode → File → New → Project → iOS → App，名字填 `AbyssLink`，Interface 选 **SwiftUI**，Language 选 **Swift**。
2. 删除自动生成的 `ContentView.swift` 与 `AbyssLinkApp.swift`。
3. 把本目录 `Sources/` 下的全部 `.swift` 拖进工程（勾选 "Copy items if needed"）。
4. 在 target 的 Info 里补上这几项（Build Settings → Info.plist Values 或直接编辑 Info.plist）：
   - `NSMotionUsageDescription`：体感接管需要读取设备姿态……
   - `NSLocalNetworkUsageDescription`：需要连接到机器人 WiFi 模块的 TCP 端口……
   - `NSPhotoLibraryUsageDescription`：选择一张照片作为操作员头像。
   - `UIUserInterfaceStyle` = `Dark`，`UISupportedInterfaceOrientations` 只留竖屏。
5. 选择 Team 后运行。

> 最低部署版本 17.0。工程锁定竖屏，视觉基准 iPhone 15 / 16。

---

## 2. 目录

```text
Sources/
├─ AbyssApp.swift      入口、启动页、主壳、底部 dock（含独立急停浮钮）
├─ Core.swift          领域模型、字段校验、PBKDF2、ABYSS-LINK/1 编解码、体感映射
├─ Theme.swift         色板 / 字体 / 液态玻璃 / 全屏光场背景
├─ Glyphs.swift        全部图标由 Canvas 手绘
├─ Components.swift    输入框、玻璃按钮、菜单行、弹窗、Toast、详情页骨架、鱼头像
├─ Stores.swift        设置 / 航迹 / 头像 / 账号与会话持久化
├─ RobotLink.swift     TCP（Network.framework）与仿真传输、发送队列、看门狗、心跳、重连
├─ Control.swift       体感传感器（CoreMotion）、应用状态、控制模式
├─ AuthView.swift      登录 / 注册 / 本机验证码投递
├─ DriveView.swift     驾驶台：环形四向盘、遥测、速度、体感、链路配置弹层
├─ TrailView.swift     航迹：摘要、过滤、逐帧详情、JSON 导出
├─ MainViews.swift     编队、我的
└─ DetailViews.swift   资料 / 设备 / 偏好 / 安全 / 存储
```

---

## 3. 功能对齐（与安卓精简版一致）

| 模块 | iOS 实现 |
| --- | --- |
| 账号 | 账号 + 密码 + 6 位验证码；注册含手机号 / 邮箱 / 显示名即时校验 |
| 验证码 | 加密随机（`SecRandomCopyBytes` → 6 位）、5 分钟有效、5 次尝试、60 秒重发倒计时；本机玻璃弹窗投递 |
| 密码 | PBKDF2-HMAC-SHA256，120000 次迭代，256 bit，16 字节随机盐；摘要与安卓端算法参数一致 |
| 会话 | 登录态存 `UserDefaults`，重启保持；退出登录回收链路 |
| 驾驶 | 按住四向键持续运动，松手立即 `STOP`；20–100% 推进；底部独立急停浮钮 |
| 安全 | 2.2 秒无续租自动停车；退到后台 / 离开驾驶台主动释放 |
| 通信 | 真机 TCP（`NWConnection`）+ 仿真链路（ACK / TLM / ERR 注入）；4 秒心跳、2.5 秒 ACK 超时、2.4 秒自动重连 |
| 体感 | CoreMotion 姿态 → 死区 / 主方向 / 灵敏度 / pitch 反向，映射曲线与安卓端同一套公式 |
| 航迹 | 原始帧时间线、全部 / 指令 / 系统 / 未确认过滤、逐帧详情、JSON 导出（系统分享面板）、清空 |
| 编队 | 小组身份卡、三人花名册、实训坐标 |
| 我的 | 头像（PhotosUI + 512px 压裁）、资料编辑、设备链路、触感与声效、隐私与安全、数据与存储 |

---

## 4. 验证路径（无硬件也能走完）

1. 启动 → 「使用演示账号」→ 自动填充 `yuyu` / `123456` 并弹出 6 位验证码。
2. 输入验证码 → 进入驾驶台，默认仿真链路自动连接。
3. 按住方向键 → 松开；观察航迹页出现 `MOVE` / `STOP` 帧与 ACK。
4. 打开「体感接管」→ 真机倾斜手机；模拟器上可切回按键。
5. 航迹页 → 导出 → 系统分享面板 → 存文件 / 发给自己。

真机联调：手机接入 STM32 的 WiFi 模块热点 → 「设备与链路」填模块 IP（常见 `192.168.4.1`）与透传端口（默认 `8080`）→ 保存并连接。

---

## 5. 与安卓端的三处实现差异

1. **持久化**：iOS 用 `Application Support` 下的 JSON（账号 / 设置 / 航迹）与 JPEG（头像），没有引入 SQLite；数据量上限同为 500 帧。
2. **航次统计**：两端都已删除独立「航次」模块，ACK 率与异常数直接由航迹帧计算，避免两套统计口径。
3. **提示音**：iOS 用 `AudioServicesPlaySystemSound` 的系统提示音，安卓用 `ToneGenerator`。

---

## 6. 已知限制

- 本工程在 Windows 环境下编写，**尚未在 macOS/Xcode 上实际编译过**；首次打开若出现少量 API 适配问题（如系统版本差异），按编译器提示改一行即可。
- 未包含 AppIcon 与 LaunchScreen 资源，Xcode 会用默认图标；需要的话补一个 1024×1024 的 `Assets.xcassets`。
- 应用锁竖屏；iPad 未做适配（`TARGETED_DEVICE_FAMILY = 1`）。
