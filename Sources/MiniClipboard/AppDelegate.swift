import AppKit
import Carbon.HIToolbox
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
