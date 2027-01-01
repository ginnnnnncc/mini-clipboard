import AppKit
import Carbon.HIToolbox
import UniformTypeIdentifiers
import os
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let logger = Logger(subsystem: "com.gin.miniclipboard", category: "AppDelegate")

    private var statusItem: NSStatusItem?
    private var monitor: ClipboardMonitor?
    private let store = ClipboardStore(maxCount: 100)
    private var panelController: HistoryPanelController?
    private var hotKey: GlobalHotKey?
    private var settingsWindow: HotKeySettingsController?
    private var toggleMenuItem: NSMenuItem?
    private var pasteStateMenuItem: NSMenuItem?
    private var persistenceMenuItem: NSMenuItem?
    private var isDemoRunning = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        HotKeyConfig.registerDefaults()
        HistoryPanelController.SelectionPillConfig.registerDefaults()
        PersistenceConfig.registerDefaults()

        let panel = HistoryPanelController(store: store)
        panel.onPick = { [weak self, weak panel] item in
            guard let self, let panel else { return }
            item.writeToPasteboard()
            self.monitor?.ignoreNextChange()
            panel.hide()
            if PasteSimulator.isTrusted {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    PasteSimulator.paste()
                }
            }
        }
        panel.onCopy = { [weak self] item in
            item.writeToPasteboard()
            self?.monitor?.ignoreNextChange()
        }
        panelController = panel

        // 持久化开启时恢复历史记录
        if PersistenceConfig.isEnabled {
            store.loadFromDisk()
        }

        monitor = ClipboardMonitor { [weak self, weak panel] kind in
            self?.store.add(kind)
            panel?.reload()
        }
        monitor?.start()

        setupStatusItem()

        hotKey = GlobalHotKey(keyCode: HotKeyConfig.keyCode, modifiers: HotKeyConfig.modifiers) { [weak panel] in
            Self.logger.info("快捷键触发")
            panel?.toggle()
        }
        updateToggleMenuItem()

        // 演示模式：供录制 GIF 触发（应用自身驱动 UI，不读取真实剪贴板内容）
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(runDemo),
            name: Notification.Name("com.gin.miniclipboard.demo"),
            object: nil)
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let symbol = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "剪贴板历史") {
            item.button?.image = symbol
        } else {
            item.button?.title = "📋"
        }

        let menu = NSMenu()

        let toggle = menu.addItem(withTitle: "", action: #selector(togglePanel), keyEquivalent: "")
        toggleMenuItem = toggle

        let settingsItem = menu.addItem(withTitle: "自定义选项…", action: #selector(openSettings), keyEquivalent: ",")
        // macOS 27 起系统会自动为菜单项显示图标，显式隐藏
        if #available(macOS 27.0, *) {
            settingsItem.preferredImageVisibility = .hidden
        }

        menu.addItem(.separator())

        let persistence = menu.addItem(
            withTitle: "持久化历史记录",
            action: #selector(togglePersistence),
            keyEquivalent: "")
        persistenceMenuItem = persistence

        menu.addItem(withTitle: "清空历史（保留已固定）", action: #selector(clearHistory), keyEquivalent: "")

        let pasteState = menu.addItem(
            withTitle: PasteSimulator.isTrusted
                ? "✓ 已授权自动粘贴"
                : "未授权自动粘贴（点击条目仅复制）",
            action: nil, keyEquivalent: "")
        pasteState.isEnabled = false
        pasteStateMenuItem = pasteState

        menu.addItem(.separator())
        menu.addItem(withTitle: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    /// 菜单每次打开时刷新显示状态
    func menuWillOpen(_ menu: NSMenu) {
        updateToggleMenuItem()
        pasteStateMenuItem?.title = PasteSimulator.isTrusted
            ? "✓ 已授权自动粘贴"
            : "未授权自动粘贴（点击条目仅复制）"
        persistenceMenuItem?.state = PersistenceConfig.isEnabled ? .on : .off
    }

    /// 菜单项上展示当前快捷键
    private func updateToggleMenuItem() {
        guard let toggleMenuItem else { return }
        let combo = HotKeyFormatter.string(keyCode: HotKeyConfig.keyCode, carbonModifiers: HotKeyConfig.modifiers)
        toggleMenuItem.title = "显示 / 隐藏历史  \(combo)"
        let key = HotKeyFormatter.displayString(for: HotKeyConfig.keyCode)
        toggleMenuItem.keyEquivalent = key.count == 1 ? key.lowercased() : ""
        toggleMenuItem.keyEquivalentModifierMask = HotKeyFormatter.cocoaModifiers(from: HotKeyConfig.modifiers)
    }

    /// 应用新快捷键：注册成功后持久化并刷新菜单
    @discardableResult
    private func applyHotKey(keyCode: UInt32, modifiers: UInt32) -> Bool {
        guard let hotKey, hotKey.update(keyCode: keyCode, modifiers: modifiers) else { return false }
        HotKeyConfig.keyCode = keyCode
        HotKeyConfig.modifiers = modifiers
        updateToggleMenuItem()
        return true
    }

    // MARK: - Actions

    @objc private func togglePanel() {
        panelController?.toggle()
    }

    /// 开关历史持久化：开启时立即落盘，关闭时清除磁盘数据
    @objc private func togglePersistence() {
        let enabled = !PersistenceConfig.isEnabled
        PersistenceConfig.isEnabled = enabled
        persistenceMenuItem?.state = enabled ? .on : .off
        if enabled {
            store.scheduleSave()
        } else {
            store.deletePersistedHistory()
        }
    }

    // MARK: - 演示模式（录制 GIF 用）

    /// 演示序列：临时替换为演示数据 → 展示面板 → 弹簧选择 → 搜索过滤 → 关闭并恢复
    @objc private func runDemo() {
        guard !isDemoRunning, let panel = panelController else { return }
        isDemoRunning = true
        Self.logger.info("演示模式开始")

        let backup = store.items
        store.replaceItemsForDemo(Self.demoItems())
        panel.reload()
        panel.show()
        panel.logDemoRect()

        var t: TimeInterval = 1.4
        for _ in 0..<4 {
            let delay = t
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.panelController?.moveSelection(1)
            }
            t += 0.9
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in
            self?.panelController?.demoSetSearch("剪贴")
        }
        t += 2.0
        DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in
            self?.panelController?.demoSetSearch("")
        }
        t += 1.5
        DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in
            guard let self else { return }
            self.panelController?.hide()
            self.store.replaceItemsForDemo(backup)
            self.panelController?.reload()
            self.isDemoRunning = false
            Self.logger.info("演示模式结束")
        }
    }

    /// 演示数据：程序化生成，不含真实剪贴板内容
    private static func demoItems() -> [ClipboardItem] {
        var items: [ClipboardItem] = []
        if let png = demoImageData() {
            items.append(ClipboardItem(kind: .png(png)))
        }
        let texts = [
            "MiniClipboard — macOS 剪贴板历史管理小工具",
            "按 ⌘⇧V 或点击菜单栏图标呼出 / 隐藏面板",
            "自动记录复制过的文本与图片，去重后置顶显示",
            "多行文本条目：行高按实际行数自适应\n最多显示三行，超出尾部截断\n连续换行合并为一个",
            "点击条目或按回车即可粘贴到当前应用",
            "右键菜单：复制并粘贴 / 仅复制 / 固定 / 删除",
            "顶部搜索框实时过滤，↑↓ 移动选择，Esc 关闭",
            "选中切换带 iOS 风格弹簧动画，参数可自定义",
        ]
        for text in texts {
            items.append(ClipboardItem(kind: .text(text)))
        }
        return items
    }

    /// 程序化生成示例图片（渐变 + 圆角色块）
    private static func demoImageData() -> Data? {
        let w = 480, h = 300
        guard let ctx = CGContext(
            data: nil, width: w, height: h,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
            let gradient = CGGradient(
                colorsSpace: nil,
                colors: [
                    CGColor(red: 0.28, green: 0.34, blue: 0.95, alpha: 1),
                    CGColor(red: 0.10, green: 0.73, blue: 0.62, alpha: 1),
                ] as CFArray,
                locations: [0, 1])
        else { return nil }
        ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: w, y: h), options: [])
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.85))
        for i in 0..<3 {
            let rect = CGRect(x: 40 + CGFloat(i) * 150, y: 80, width: 120, height: 140)
            ctx.addPath(CGPath(roundedRect: rect, cornerWidth: 16, cornerHeight: 16, transform: nil))
        }
        ctx.fillPath()
        guard let image = ctx.makeImage() else { return nil }
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(
            data, UTType.png.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(dest, image, nil)
        CGImageDestinationFinalize(dest)
        return data as Data
    }

    @objc private func openSettings() {
        if settingsWindow == nil {
            settingsWindow = HotKeySettingsController(onApply: { [weak self] keyCode, modifiers in
                self?.applyHotKey(keyCode: keyCode, modifiers: modifiers) ?? false
            })
        }
        settingsWindow?.show()
    }

    @objc private func clearHistory() {
        store.clearUnpinned()
        panelController?.reload()
    }

    /// Esc 关闭面板（搜索框获得焦点时，事件沿响应链传到这里）
    func cancelOperation(_ sender: Any?) {
        panelController?.hide()
    }
}
