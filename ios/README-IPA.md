# 怎么拿到 IPA

iOS 的安装包必须由 **macOS + Xcode** 编译（`xcodebuild` 只跑在 macOS 上），Windows 上没有任何办法生成一个真能装进 iPhone 的 IPA。
所以这里给三条路，任选其一，都能在 10 分钟内拿到 `AbyssLink-unsigned.ipa`。

---

## 路线 A：GitHub Actions（没有 Mac 也能出，推荐）

仓库里已经放好流水线：`.github/workflows/ios-ipa.yml`。

1. 在 GitHub 新建一个仓库（public 免费无限跑 macOS runner；private 每月 2000 分钟，macOS 按 10 倍计费 ≈ 200 分钟，一次构建约 6–10 分钟）。
2. 把整个项目推上去（至少要有 `ios/` 和 `.github/`）：

```bash
cd 你的项目目录
git init
git add ios .github
git commit -m "Add iOS app + CI"
git branch -M main
git remote add origin git@github.com:<你的账号>/<仓库名>.git
git push -u origin main
```

3. 打开仓库 → **Actions** → 左侧 **Build iOS IPA** → 右侧 **Run workflow**。
4. 跑完点进那次运行，页面底部 **Artifacts** 下载 `AbyssLink-unsigned-ipa`，解压得到 `AbyssLink-unsigned.ipa`。

流水线做的事：装 XcodeGen → `xcodegen generate` → `xcodebuild` Release 编译（关闭签名）→ 打成 `Payload/AbyssLink.app` 的 zip → 上传产物。
如果编译失败，`build-log` 产物里有完整日志，把报错贴回来即可。

---

## 路线 B：借一台 Mac（最快，约 5 分钟）

```bash
cd ios/AbyssLink
bash build-ipa.sh
```

脚本会自己装 XcodeGen、生成工程、编译、打包，产物在同目录 `AbyssLink-unsigned.ipa`。
想直接在 Xcode 里跑真机：`xcodegen generate && open AbyssLink.xcodeproj`，选好 Team 后 Run。

---

## 路线 C：Codemagic（纯网页，也要挂 Git 仓库）

1. 用 GitHub 账号登录 <https://codemagic.io>，添加同一仓库。
2. Workflow 选 iOS，Build 命令填：

```bash
cd ios/AbyssLink
brew install xcodegen
xcodegen generate
xcodebuild -project AbyssLink.xcodeproj -scheme AbyssLink -configuration Release -sdk iphoneos \
  -destination "generic/platform=iOS" -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
mkdir -p Payload && cp -R build/Build/Products/Release-iphoneos/AbyssLink.app Payload/
zip -qry AbyssLink-unsigned.ipa Payload
```

3. Artifacts 里下载同名 IPA。

---

## 拿到 IPA 之后：签名安装

未签名 IPA **不能**直接装，iOS 强制要有签名。可选：

| 方式 | 说明 | 有效期 |
| --- | --- | --- |
| Sideloadly / AltStore（自己 Apple ID） | 电脑端工具，用免费 Apple ID 签，装到手机 | 7 天，到期重签 |
| 付费开发者账号（$99/年） | Xcode 或 CI 里配证书，出正式签名的 IPA，可分享给同学 | 1 年 |
| TrollStore | 只对特定 iOS 版本有效，靠系统漏洞永久签名 | 视系统版本 |
| 找有企业证书的人代签 | 校园/外包常见做法，稳定性看证书 | 视证书 |

**Sideloadly 的流程**（Windows 上就能操作）：
1. 电脑装 iTunes（微软商店版即可）与 Sideloadly。
2. 数据线连 iPhone，信任设备。
3. 把 `AbyssLink-unsigned.ipa` 拖进 Sideloadly，填自己的 Apple ID，Start。
4. 手机上「设置 → 通用 → VPN 与设备管理」里信任该开发者证书，然后打开 App。

> 免费 Apple ID 签名的 App 每 7 天要重签一次；课程答辩期间够用。

---

## 说明

- 工程当前是 **未签名** 构建，不依赖任何证书，因此 CI 不需要配置 Secrets。
- 如果 CI 第一次跑报编译错，属于我这边 Windows 环境无法验证的遗留适配问题，把 `build-log` 里的报错发来，我直接改。
