#!/bin/bash
# Build SwitchHost and install to /Applications
set -e

cd "$(dirname "$0")"

echo "🔨 Generating Xcode project..."
xcodegen generate

echo "🏗  Building..."
xcodebuild \
  -project SwitchHost.xcodeproj \
  -scheme SwitchHost \
  -configuration Debug \
  -derivedDataPath /tmp/switchhost-build \
  build 2>&1 | grep -E "error:|warning:|BUILD |CodeSign" | grep -v "^note:"

APP="/tmp/switchhost-build/Build/Products/Debug/SwitchHost.app"

if [ -d "$APP" ]; then
  echo "📦 Installing to /Applications..."
  pkill -f "SwitchHost.app" 2>/dev/null || true
  cp -r "$APP" /Applications/SwitchHost.app
  echo "✅ 安装完成，正在启动..."
  open /Applications/SwitchHost.app
fi
