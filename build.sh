#!/bin/bash
# 在 macOS 上把当前目录的 index.html + icon.png 打包成 ~/Applications/番茄钟.app
# 用法：./build.sh
set -e
cd "$(dirname "$0")"

APP="$HOME/Applications/番茄钟.app"
mkdir -p "$HOME/Applications"

# 图标 -> icns
TMP=$(mktemp -d)
ICONSET="$TMP/AppIcon.iconset"
mkdir -p "$ICONSET"
sips -z 1024 1024 icon.png --out "$TMP/icon1024.png" >/dev/null
for s in 16 32 128 256 512; do
  sips -z $s $s "$TMP/icon1024.png" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  d=$((s*2))
  sips -z $d $d "$TMP/icon1024.png" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$TMP/AppIcon.icns"

# 组装 app 包
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$TMP/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
cp index.html "$APP/Contents/Resources/index.html"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>番茄钟</string>
  <key>CFBundleDisplayName</key><string>番茄钟</string>
  <key>CFBundleIdentifier</key><string>local.zhang.pomodoro</string>
  <key>CFBundleVersion</key><string>1.0</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleExecutable</key><string>pomodoro</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
</dict>
</plist>
PLIST

cat > "$APP/Contents/MacOS/pomodoro" <<'SH'
#!/bin/sh
DIR="$(cd "$(dirname "$0")/../Resources" && pwd)"
exec /usr/bin/open "$DIR/index.html"
SH
chmod +x "$APP/Contents/MacOS/pomodoro"

/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP" || true
rm -rf "$TMP"
echo "已重新打包：$APP"
