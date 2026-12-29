#!/bin/bash
# 把 index.html 打包成原生 macOS 应用（Swift + WKWebView，不是浏览器壳）
# 用法：./build.sh            只打包到 build/番茄钟.app
#      ./build.sh --install  打包并装到 ~/Applications
set -e
cd "$(dirname "$0")"

APP_NAME="番茄钟"
OUT="$PWD/build/${APP_NAME}.app"

echo "▸ 1/4 编译 Swift 外壳"
mkdir -p build
swiftc -O mac/main.swift -o build/pomodoro -framework Cocoa -framework WebKit

echo "▸ 2/4 生成图标"
rm -rf build/AppIcon.iconset && mkdir -p build/AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s icon.png --out "build/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  d=$((s * 2))
  sips -z $d $d icon.png --out "build/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns

echo "▸ 3/4 组装 app 包"
rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
cp build/pomodoro "$OUT/Contents/MacOS/pomodoro"
cp index.html "$OUT/Contents/Resources/index.html"
cp build/AppIcon.icns "$OUT/Contents/Resources/AppIcon.icns"

cat > "$OUT/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>              <string>番茄钟</string>
    <key>CFBundleDisplayName</key>       <string>番茄钟</string>
    <key>CFBundleIdentifier</key>        <string>com.xuedinge.pomodoro</string>
    <key>CFBundleExecutable</key>        <string>pomodoro</string>
    <key>CFBundlePackageType</key>       <string>APPL</string>
    <key>CFBundleSignature</key>         <string>????</string>
    <key>CFBundleShortVersionString</key><string>2.0.0</string>
    <key>CFBundleVersion</key>           <string>2</string>
    <key>CFBundleIconFile</key>          <string>AppIcon</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>LSMinimumSystemVersion</key>    <string>12.0</string>
    <key>NSHighResolutionCapable</key>   <true/>
    <key>LSUIElement</key>               <false/>
    <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
</dict>
</plist>
PLIST

plutil -lint "$OUT/Contents/Info.plist" >/dev/null
chmod +x "$OUT/Contents/MacOS/pomodoro"

echo "▸ 4/4 本地签名（ad-hoc，避免 Gatekeeper 唠叨）"
codesign --force --deep --sign - "$OUT" 2>/dev/null || echo "    跳过签名"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$OUT" 2>/dev/null || true

echo "✓ 已生成：$OUT"

if [ "$1" = "--install" ]; then
  DEST="$HOME/Applications/${APP_NAME}.app"
  mkdir -p "$HOME/Applications"
  osascript -e 'tell application "番茄钟" to quit' >/dev/null 2>&1 || true
  pkill -x pomodoro >/dev/null 2>&1 || true
  sleep 1
  rm -rf "$DEST"
  cp -R "$OUT" "$DEST"
  echo "✓ 已安装：$DEST"
  echo "  双击即可打开；也可拖到 Dock 上。"
fi
