#!/usr/bin/env bash
# 在 macOS 上一键产出未签名 IPA：bash build-ipa.sh
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "未找到 xcodegen，尝试用 Homebrew 安装…"
  brew install xcodegen
fi

xcodegen generate

xcodebuild \
  -project AbyssLink.xcodeproj \
  -scheme AbyssLink \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  ONLY_ACTIVE_ARCH=NO \
  build

APP="build/Build/Products/Release-iphoneos/AbyssLink.app"
if [ ! -d "$APP" ]; then
  echo "构建产物不存在：$APP"
  exit 1
fi

rm -rf Payload AbyssLink-unsigned.ipa
mkdir -p Payload
cp -R "$APP" Payload/
zip -qry AbyssLink-unsigned.ipa Payload

echo "已生成：$(pwd)/AbyssLink-unsigned.ipa"
echo "下一步：用 Sideloadly / AltStore 以你自己的 Apple ID 签名后安装。"
