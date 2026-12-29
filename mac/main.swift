// 番茄钟 · 原生 macOS 外壳
// 用 WKWebView 承载 index.html，提供真正的桌面窗口、Dock 图标、原生通知与提示音
// 编译：swiftc -O mac/main.swift -o build/pomodoro -framework Cocoa -framework WebKit

import Cocoa
import WebKit

let kWindowWidth: CGFloat = 440
let kWindowHeight: CGFloat = 700

final class AppDelegate: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate {

    var window: NSWindow!
    var webView: WKWebView!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.appearance = NSAppearance(named: .darkAqua)
        buildMenu()

        let config = WKWebViewConfiguration()
        // 允许页面在无用户交互时播放音频（提示音需要）
        config.mediaTypesRequiringUserActionForPlayback = []

        let controller = WKUserContentController()
        controller.add(self, name: "pomo")
        // 注入一点样式：告诉页面"我在原生窗口里"，顺便去掉浏览器式滚动条
        let css = "html,body{overflow:hidden} body{padding:10px 0}"
        let script = WKUserScript(source: "var s=document.createElement('style');s.textContent=\(jsString(css));document.head.appendChild(s);document.documentElement.classList.add('native-app');",
                                  injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        controller.addUserScript(script)
        config.userContentController = controller

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.setValue(false, forKey: "drawsBackground")   // 避免加载时白闪

        let rect = NSRect(x: 0, y: 0, width: kWindowWidth, height: kWindowHeight)
        window = NSWindow(contentRect: rect,
                          styleMask: [.titled, .closable, .miniaturizable],
                          backing: .buffered,
                          defer: false)
        window.title = "番茄钟"
        window.backgroundColor = NSColor(srgbRed: 0.043, green: 0.047, blue: 0.059, alpha: 1)
        window.contentView = webView
        window.isReleasedWhenClosed = false
        window.center()
        window.setFrameAutosaveName("PomodoroMainWindow")
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        loadPage()
    }

    func loadPage() {
        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
            return
        }
        // 开发模式：从当前工作目录找 index.html
        let dev = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("index.html")
        if FileManager.default.fileExists(atPath: dev.path) {
            webView.loadFileURL(dev, allowingReadAccessTo: dev.deletingLastPathComponent())
        } else {
            showErrorPage("找不到 index.html，请重新运行 build.sh 打包。")
        }
    }

    func showErrorPage(_ text: String) {
        let html = "<html><body style='background:#15171c;color:#eee;font:14px -apple-system;padding:24px'>\(text)</body></html>"
        webView.loadHTMLString(html, baseURL: nil)
    }

    // 窗口关闭即退出
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func buildMenu() {
        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu()
        appItem.submenu = appMenu
        appMenu.addItem(withTitle: "关于 番茄钟", action: nil, keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "隐藏 番茄钟", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "隐藏其他", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "退出 番茄钟", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        NSApp.mainMenu = mainMenu
    }

    // MARK: - JS -> Swift 桥
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "pomo", let body = message.body as? [String: Any] else { return }
        let title = (body["title"] as? String) ?? "番茄钟"
        let text  = (body["body"] as? String) ?? ""

        // 1) 声音：直接播系统音，最稳（不依赖页面音频权限）
        if let s = NSSound(named: NSSound.Name("Glass")) {
            s.stop()
            s.play()
        }
        // 2) 通知：走 osascript，免受"未签名 app 不给通知权限"的限制
        let escapedTitle = appleScriptEscape(title)
        let escapedText  = appleScriptEscape(text)
        let cmd = "display notification \"\(escapedText)\" with title \"\(escapedTitle)\""
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", cmd]
        try? p.run()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - 小工具

func jsString(_ s: String) -> String {
    let escaped = s
        .replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\"", with: "\\\"")
        .replacingOccurrences(of: "\n", with: "\\n")
    return "\"\(escaped)\""
}

func appleScriptEscape(_ s: String) -> String {
    return s
        .replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\"", with: "\\\"")
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
