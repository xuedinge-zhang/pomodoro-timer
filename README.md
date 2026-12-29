# 🍅 番茄钟 · Pomodoro

一个**独立的 macOS 桌面应用**（原生窗口，不是浏览器里打开的网页），同时保留一个**单文件、零依赖**的网页版本，任何系统双击即用。

![截图](docs/screenshot.png)

## 两种用法

| 形态 | 怎么用 | 说明 |
|---|---|---|
| **macOS 原生 app** | 双击 `~/Applications/番茄钟.app` | 自己的窗口、Dock 图标、原生提示音与系统通知，不打开浏览器 |
| 网页版 | 双击 `index.html` | 任意系统任意浏览器 |

## 功能

- **25 / 5 / 15 分钟**三段式：专注 → 短休息，每完成 4 个番茄自动进入长休息
- **圆环倒计时**，三种模式各自配色（专注红、休息绿、长休息蓝）
- **开始 / 暂停 / 重置 / 跳过**，暂停后可继续，进度不丢
- **完成提示**：原生版由系统播放提示音 + 发出 macOS 通知；网页版用 WebAudio 合成提示音
- **今日统计**：今日番茄数、专注分钟数、距离长休息还差几个
- **可改参数**：三个时长、长休息周期、是否自动进入下一阶段、是否响铃
- 数据本地保存，关掉再开还在；跨天自动清零；不联网、不采集任何数据

## 快捷键

| 键 | 作用 |
|---|---|
| `空格` | 开始 / 暂停 |
| `R` | 重置当前阶段 |
| `N` | 跳过当前阶段 |
| `1` / `2` / `3` | 切到 专注 / 短休息 / 长休息 |
| `Esc` | 关闭设置面板 |
| `⌘Q` | 退出应用 |

## 自己重新构建

改完 `index.html` 之后，一条命令重打包：

```bash
./build.sh             # 只生成 build/番茄钟.app
./build.sh --install   # 顺手装到 ~/Applications
```

需要 macOS 自带的 `swiftc`（Command Line Tools 即可，不需要完整 Xcode）。

## 实现说明

- **外壳**：`mac/main.swift`，Swift + `WKWebView`。窗口 440×700、深色外观、无地址栏；关闭窗口即退出；带"关于/隐藏/退出"菜单（`⌘Q` 可用）。
- **页面**：全部界面在 `index.html` 一个文件里（HTML + CSS + JS 全内联），没有构建步骤、没有 npm 依赖。
- **桥接**：页面检测到 `window.webkit.messageHandlers.pomo` 时，把"阶段结束"事件交给原生层处理——`NSSound` 播系统音、`osascript` 发通知，避开了浏览器在 `file://` 下不给通知权限的限制。用浏览器打开时自动退回 WebAudio + Notifications，行为不变。
- **计时**：用**截止时间戳**而不是逐秒递减，所以窗口被遮挡、电脑休眠唤醒后，时间依然准确（误差不累积）。
- **持久化**：原生版存在 WebKit 的本地存储里（`~/Library/WebKit/com.xuedinge.pomodoro/`），网页版存在浏览器 `localStorage`；两边互不干扰。

## 目录

```
index.html        主程序（HTML + CSS + JS 全在内）
mac/main.swift    原生外壳（Swift + WKWebView）
icon.png          图标源图 1024×1024
build.sh          打包脚本：编译 → 生成 icns → 组装 .app → 本地签名
docs/             截图
```

---

MIT License
