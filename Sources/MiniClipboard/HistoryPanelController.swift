import AppKit
import Carbon.HIToolbox
import os

/// 支持键盘操作的表格：Enter 选用 / Delete 删除 / Esc 关闭 / ↑↓ 转交控制器
/// （统一走弹簧选中动画，避免系统默认的瞬时滚动）
final class HistoryTableView: NSTableView {
    var onEnter: (() -> Void)?
    var onDelete: (() -> Void)?
    var onEscape: (() -> Void)?
    var onArrowUp: (() -> Void)?
    var onArrowDown: (() -> Void)?

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case UInt16(kVK_Return): onEnter?()
        case UInt16(kVK_Delete): onDelete?()
        case UInt16(kVK_Escape): onEscape?()
        case UInt16(kVK_UpArrow):
            if let onArrowUp {
                onArrowUp()
            } else {
                super.keyDown(with: event)
            }
        case UInt16(kVK_DownArrow):
            if let onArrowDown {
                onArrowDown()
            } else {
                super.keyDown(with: event)
            }
        default: super.keyDown(with: event)
        }
    }

    /// 列表空白区域（最后一行下方）作为面板背景，可直接拖动面板
    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if row(at: point) < 0 {
            window?.performDrag(with: event)
            return
        }
        super.mouseDown(with: event)
    }
}

/// 回车 / 上下键回调的文本输入框（上下键转交列表选择，仅响应左右方向键）
final class ReturnKeyTextField: NSTextField {
    var onReturn: (() -> Void)?
    var onArrowUp: (() -> Void)?
    var onArrowDown: (() -> Void)?

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case UInt16(kVK_Return):
            onReturn?()
        case UInt16(kVK_UpArrow):
            if let onArrowUp {
                onArrowUp()
            } else {
                super.keyDown(with: event)
            }
        case UInt16(kVK_DownArrow):
            if let onArrowDown {
                onArrowDown()
            } else {
                super.keyDown(with: event)
            }
        default:
            super.keyDown(with: event)
        }
    }
}

/// 液态玻璃搜索框：NSGlassEffectView 胶囊 + 原生输入组件组合。
/// AppKit 无液态玻璃搜索控件（系统设置的玻璃搜索框由 SwiftUI 渲染），
/// 此为 AppKit 下的原生等价实现，无任何自绘。
final class GlassSearchField: NSView {
    var onReturn: (() -> Void)?
    /// 上下方向键转交列表选择
    var onArrowUp: (() -> Void)? {
        get { textField.onArrowUp }
        set { textField.onArrowUp = newValue }
    }
    var onArrowDown: (() -> Void)? {
        get { textField.onArrowDown }
        set { textField.onArrowDown = newValue }
    }

    let textField = ReturnKeyTextField()
    private let glass = NSGlassEffectView()
    private let iconView = NSImageView()
    private let clearButton = NSButton()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        // 玻璃胶囊背景（40pt 高 → 20pt 圆角即胶囊形）
        glass.cornerRadius = 20
        glass.style = .regular
        if #available(macOS 27.0, *) {
            glass.effectIsInteractive = true
        }
        glass.translatesAutoresizingMaskIntoConstraints = false
        addSubview(glass)

        let row = NSView()
        row.translatesAutoresizingMaskIntoConstraints = false
        glass.contentView = row

        iconView.image = NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: "搜索")?
            .withSymbolConfiguration(.init(pointSize: 14, weight: .medium))
        iconView.contentTintColor = .secondaryLabelColor
        iconView.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(iconView)

        textField.isBezeled = false
        textField.isBordered = false
        textField.drawsBackground = false
        textField.focusRingType = .none
        textField.font = .systemFont(ofSize: 14)
        textField.placeholderString = "搜索…"
        textField.onReturn = { [weak self] in self?.onReturn?() }
        textField.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(textField)

        clearButton.isBordered = false
        clearButton.image = NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: "清除")?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .regular))
        clearButton.contentTintColor = .tertiaryLabelColor
        clearButton.isHidden = true
        clearButton.target = self
        clearButton.action = #selector(clearText)
        clearButton.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(clearButton)

        NSLayoutConstraint.activate([
            glass.topAnchor.constraint(equalTo: topAnchor),
            glass.leadingAnchor.constraint(equalTo: leadingAnchor),
            glass.trailingAnchor.constraint(equalTo: trailingAnchor),
            glass.bottomAnchor.constraint(equalTo: bottomAnchor),

            row.topAnchor.constraint(equalTo: glass.topAnchor),
            row.leadingAnchor.constraint(equalTo: glass.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: glass.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: glass.bottomAnchor),

            iconView.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 14),
            iconView.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18),

            textField.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 8),
            textField.trailingAnchor.constraint(equalTo: clearButton.leadingAnchor, constant: -8),
            textField.centerYAnchor.constraint(equalTo: row.centerYAnchor),

            clearButton.trailingAnchor.constraint(equalTo: row.trailingAnchor, constant: -14),
            clearButton.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            clearButton.widthAnchor.constraint(equalToConstant: 18),
            clearButton.heightAnchor.constraint(equalToConstant: 18),
        ])

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(textDidChange),
            name: NSControl.textDidChangeNotification,
            object: textField)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 点击胶囊任意位置聚焦输入框
    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(textField)
    }

    @objc private func textDidChange() {
        clearButton.isHidden = textField.stringValue.isEmpty
    }

    @objc private func clearText() {
        textField.stringValue = ""
        clearButton.isHidden = true
        window?.makeFirstResponder(textField)
    }
}

/// 历史面板：搜索框 + 列表（非激活面板，不抢当前 App 焦点）
final class HistoryPanelController: NSObject, NSTableViewDataSource, NSTableViewDelegate, NSMenuDelegate, NSWindowDelegate, NSTextFieldDelegate {
    private static let logger = Logger(subsystem: "com.gin.miniclipboard", category: "Panel")

    var onPick: ((ClipboardItem) -> Void)?
    var onCopy: ((ClipboardItem) -> Void)?

    private let store: ClipboardStore
    private var filtered: [ClipboardItem] = []
    private var query = ""
    private var hasPositioned = false

    private let panel: NSPanel
    private var tableView: HistoryTableView!
    private var searchField: NSTextField!
    private var emptyLabel: NSTextField!
    private var permissionBar: NSView!
    private var permissionLabel: NSTextField!
    private var permissionButton: NSButton!
    private var permissionBarHeight: NSLayoutConstraint!

    private var globalMouseMonitor: Any?
    /// 面板刚显示后的短暂窗口期内忽略“失焦隐藏”，避免瞬态事件把面板立刻藏掉
    private var suppressAutoHideUntil = Date.distantPast
    /// 面板可见期间每秒轮询辅助功能授权状态（授权后提示条自动消失）
    private var trustPollTimer: Timer?
    private var lastTrustedState = false
    /// 共享选中胶囊：清玻璃，带弹簧动画在行间移动（iOS 风格回弹）
    private let selectionPill = NSGlassEffectView()

    init(store: ClipboardStore) {
        self.store = store

        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 520),
            styleMask: [.titled, .closable, .resizable, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false)

        super.init()

        panel.title = "剪贴板历史"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.minSize = NSSize(width: 280, height: 320)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.delegate = self

        buildUI()
        updatePermissionBar()
        reload()

        // 失焦自动隐藏：点击本 App 之外的任何地方（鼠标全局监听，无需辅助功能权限）
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            self?.hideIfShown(reason: "点击其他窗口")
        }
        // 失焦自动隐藏：切换到其他 App（⌘Tab / Dock 等）
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(otherAppActivated(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil)
    }

    deinit {
        stopTrustPolling()
        if let globalMouseMonitor {
            NSEvent.removeMonitor(globalMouseMonitor)
        }
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - 公开方法

    func show() {
        if !hasPositioned {
            positionPanel()
            hasPositioned = true
        }
        updatePermissionBar()
        reload()
        // 面板重新打开：选中胶囊直接就位，不播放滑动动画
        updateSelectionPill(animated: false)
        suppressAutoHideUntil = Date().addingTimeInterval(0.3)
        panel.makeKeyAndOrderFront(nil)
        // 打开即聚焦搜索框，可直接输入搜索
        panel.makeFirstResponder(searchField)
        startTrustPolling()
        Self.logger.info("面板显示")
    }

    /// 演示录制：设置搜索文本并刷新
    func demoSetSearch(_ text: String) {
        searchField.stringValue = text
        query = text
        reload()
    }

    /// 演示录制：输出面板在主显示器上的矩形（顶部为原点、四周留出阴影边距，
    /// 供 screencapture -R 使用）
    func logDemoRect() {
        guard let screen = NSScreen.main else { return }
        let f = panel.frame
        let pad: CGFloat = 24
        let rect = CGRect(
            x: f.minX - pad,
            y: screen.frame.maxY - f.maxY - pad,
            width: f.width + pad * 2,
            height: f.height + pad * 2)
        Self.logger.info("demo rect=\(Int(rect.minX)),\(Int(rect.minY)),\(Int(rect.width)),\(Int(rect.height))")
    }

    func hide() {
        panel.orderOut(nil)
        stopTrustPolling()
    }

    func toggle() {
        if panel.isVisible { hide() } else { show() }
    }

    /// 数据有变化后刷新列表
    func reload() {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if keyword.isEmpty {
            filtered = store.items
        } else {
            filtered = store.items.filter { item in
                switch item.kind {
                case .text(let text):
                    return text.localizedCaseInsensitiveContains(keyword)
                case .png, .tiff:
                    return "图片".contains(keyword)
                }
            }
        }

        tableView.reloadData()
        emptyLabel.isHidden = !filtered.isEmpty
        if !filtered.isEmpty {
            tableView.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        }
    }

    // MARK: - 失焦自动隐藏

    /// 面板拖拽过程中只重算可见行高（避免全量重算造成的卡顿）
    func windowDidResize(_ notification: Notification) {
        guard notification.object as? NSPanel === panel, tableView != nil else { return }
        let range = tableView.rows(in: tableView.visibleRect)
        guard range.length > 0 else { return }
        let indexes = IndexSet(integersIn: range.lowerBound..<range.upperBound)
        tableView.noteHeightOfRows(withIndexesChanged: indexes)
        // 行高变化后选中胶囊直接就位，不做动画
        updateSelectionPill(animated: false)
    }

    /// 拖拽结束后全量重算一次，保证离屏行高正确
    func windowDidEndLiveResize(_ notification: Notification) {
        guard notification.object as? NSPanel === panel, tableView != nil else { return }
        let count = tableView.numberOfRows
        guard count > 0 else { return }
        tableView.noteHeightOfRows(withIndexesChanged: IndexSet(integersIn: 0..<count))
    }

    private func hideIfShown(reason: String) {
        guard panel.isVisible, Date() >= suppressAutoHideUntil else { return }
        Self.logger.info("自动隐藏：\(reason, privacy: .public)")
        hide()
    }

    @objc private func otherAppActivated(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app != NSRunningApplication.current
        else { return }
        hideIfShown(reason: "切换到其他 App")
    }

    // MARK: - UI 构建

    private func buildUI() {
        guard let windowContent = panel.contentView else { return }

        // 原生液态玻璃面板
        let glass = NSGlassEffectView()
        glass.cornerRadius = 10
        glass.style = .regular
        if #available(macOS 27.0, *) {
            glass.effectIsInteractive = true
        }
        glass.frame = windowContent.bounds
        glass.autoresizingMask = [.width, .height]
        windowContent.addSubview(glass)

        let content = NSView()
        content.frame = glass.bounds
        content.autoresizingMask = [.width, .height]
        glass.contentView = content
        buildContentUI(in: content)
    }

    private func buildContentUI(in content: NSView) {
        // 搜索框：原生液态玻璃胶囊
        let glassSearch = GlassSearchField()
        glassSearch.onReturn = { [weak self] in self?.pickSelected() }
        glassSearch.onArrowUp = { [weak self] in self?.moveSelection(-1) }
        glassSearch.onArrowDown = { [weak self] in self?.moveSelection(1) }
        glassSearch.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(glassSearch)
        NSLayoutConstraint.activate([
            glassSearch.heightAnchor.constraint(equalToConstant: 40),
        ])
        let searchContainer: NSView = glassSearch
        searchField = glassSearch.textField
        // 输入时键盘事件由字段编辑器接管，上下键/回车需经 doCommandBy 拦截转发
        searchField.delegate = self

        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(scrollView)

        tableView = HistoryTableView()
        tableView.style = .fullWidth
        tableView.rowHeight = 48
        tableView.backgroundColor = .clear
        tableView.headerView = nil
        tableView.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        tableView.dataSource = self
        tableView.delegate = self
        tableView.target = self
        tableView.action = #selector(rowClicked(_:))
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("main"))
        tableView.addTableColumn(column)
        scrollView.documentView = tableView

        // 共享选中胶囊：置于所有行视图之下，随表格内容滚动
        selectionPill.style = .clear
        selectionPill.cornerRadius = 10
        selectionPill.wantsLayer = true
        selectionPill.isHidden = true
        tableView.addSubview(selectionPill, positioned: .below, relativeTo: nil)

        let rowMenu = NSMenu()
        rowMenu.delegate = self
        tableView.menu = rowMenu

        tableView.onEnter = { [weak self] in self?.pickSelected() }
        tableView.onDelete = { [weak self] in self?.deleteSelected() }
        tableView.onEscape = { [weak self] in self?.hide() }
        tableView.onArrowUp = { [weak self] in self?.moveSelection(-1) }
        tableView.onArrowDown = { [weak self] in self?.moveSelection(1) }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(searchTextChanged(_:)),
            name: NSControl.textDidChangeNotification,
            object: searchField)

        emptyLabel = NSTextField(labelWithString: "暂无剪贴板记录")
        emptyLabel.alignment = .center
        emptyLabel.textColor = .secondaryLabelColor
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(emptyLabel)

        // 底部授权提示条
        permissionBar = NSView()
        permissionBar.wantsLayer = true
        permissionBar.layer?.backgroundColor = NSColor.systemOrange.withAlphaComponent(0.12).cgColor
        permissionBar.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(permissionBar)

        permissionLabel = NSTextField(labelWithString: "未授权自动粘贴：点击条目仅复制")
        permissionLabel.font = .systemFont(ofSize: 11)
        permissionLabel.textColor = .secondaryLabelColor
        permissionLabel.translatesAutoresizingMaskIntoConstraints = false
        permissionBar.addSubview(permissionLabel)

        permissionButton = NSButton(title: "去授权", target: self, action: #selector(openAccessibilitySettings))
        permissionButton.bezelStyle = .rounded
        permissionButton.controlSize = .small
        permissionButton.translatesAutoresizingMaskIntoConstraints = false
        permissionBar.addSubview(permissionButton)

        permissionBarHeight = permissionBar.heightAnchor.constraint(equalToConstant: 0)

        NSLayoutConstraint.activate([
            searchContainer.topAnchor.constraint(equalTo: content.topAnchor, constant: 18),
            searchContainer.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 14),
            searchContainer.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -14),

            scrollView.topAnchor.constraint(equalTo: searchContainer.bottomAnchor, constant: 10),
            scrollView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            // 底部留白：最后一项胶囊底边距窗口底部 12pt（与左右胶囊边距一致）
            scrollView.bottomAnchor.constraint(equalTo: permissionBar.topAnchor, constant: -6),

            emptyLabel.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),

            permissionBar.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            permissionBar.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            permissionBar.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            permissionBarHeight,

            permissionLabel.leadingAnchor.constraint(equalTo: permissionBar.leadingAnchor, constant: 12),
            permissionLabel.centerYAnchor.constraint(equalTo: permissionBar.centerYAnchor),
            permissionLabel.trailingAnchor.constraint(lessThanOrEqualTo: permissionButton.leadingAnchor, constant: -8),

            permissionButton.trailingAnchor.constraint(equalTo: permissionBar.trailingAnchor, constant: -12),
            permissionButton.centerYAnchor.constraint(equalTo: permissionBar.centerYAnchor),
        ])
    }

    private func positionPanel() {
        guard let visibleFrame = NSScreen.main?.visibleFrame else { return }
        let size = panel.frame.size
        panel.setFrameOrigin(NSPoint(
            x: visibleFrame.midX - size.width / 2,
            y: visibleFrame.midY - size.height / 2))
    }

    private func updatePermissionBar() {
        let trusted = PasteSimulator.isTrusted
        lastTrustedState = trusted
        permissionBar.isHidden = trusted
        permissionBarHeight.constant = trusted ? 0 : 44
    }

    /// 面板可见期间轮询授权状态，授权生效后提示条立即消失
    private func startTrustPolling() {
        trustPollTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self, PasteSimulator.isTrusted != self.lastTrustedState else { return }
            self.updatePermissionBar()
            Self.logger.info("辅助功能授权状态变化：\(self.lastTrustedState ? "已授权" : "未授权")")
        }
        RunLoop.main.add(timer, forMode: .common)
        trustPollTimer = timer
    }

    private func stopTrustPolling() {
        trustPollTimer?.invalidate()
        trustPollTimer = nil
    }

    // MARK: - 行为

    private func pick(_ item: ClipboardItem) {
        onPick?(item)
    }

    private func pickSelected() {
        let row = tableView.selectedRow
        guard row >= 0, row < filtered.count else { return }
        pick(filtered[row])
    }

    /// 搜索框/表格上下键：移动列表选择（滚动由选中胶囊弹簧统一驱动）
    func moveSelection(_ delta: Int) {
        let count = filtered.count
        guard count > 0 else { return }
        let current = tableView.selectedRow
        let row: Int
        if current < 0 {
            row = delta > 0 ? 0 : count - 1
        } else {
            row = min(max(current + delta, 0), count - 1)
        }
        tableView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
    }

    // MARK: - 选中胶囊（iOS 风格弹簧动画）

    /// 选中胶囊弹簧动画参数：可在「自定义选项」窗口调整（即时生效），
    /// 也可用 defaults write com.gin.miniclipboard selectionPillDuration 等直接修改
    enum SelectionPillConfig {
        static let defaultDuration = 0.48
        static let defaultOvershoot = 0.10
        private static let durationKey = "selectionPillDuration"
        private static let overshootKey = "selectionPillOvershoot"

        static func registerDefaults() {
            UserDefaults.standard.register(defaults: [
                durationKey: defaultDuration,
                overshootKey: defaultOvershoot,
            ])
        }

        /// 回稳时长（秒，2% 准则）
        static var duration: Double {
            UserDefaults.standard.double(forKey: durationKey)
        }

        /// 过冲幅度（0~1，0 为无过冲）
        static var overshoot: Double {
            UserDefaults.standard.double(forKey: overshootKey)
        }

        static func setDuration(_ value: Double) {
            UserDefaults.standard.set(value, forKey: durationKey)
        }

        static func setOvershoot(_ value: Double) {
            UserDefaults.standard.set(value, forKey: overshootKey)
        }

        /// 由过冲幅度推导弹簧阻尼比：ζ = |ln D| / √(π² + ln²D)
        static var dampingRatio: CGFloat {
            let d = min(max(overshoot, 0.0001), 0.99)
            let lnD = -log(d)
            return CGFloat(lnD / sqrt(.pi * .pi + lnD * lnD))
        }

        /// 由回稳时长与阻尼比推导弹簧刚度：T ≈ 4/(ζω)，k = ω²
        static var stiffness: CGFloat {
            let omega = 4 / (dampingRatio * max(duration, 0.05))
            return CGFloat(omega * omega)
        }
    }

    /// 选择变化时弹簧移动选中胶囊
    func tableViewSelectionDidChange(_ notification: Notification) {
        updateSelectionPill(animated: true)
    }

    private var springTimer: Timer?
    private var springTarget: NSRect = .zero
    private var springY: CGFloat = 0
    private var springH: CGFloat = 0
    private var springYVel: CGFloat = 0
    private var springHVel: CGFloat = 0
    /// 滚动同步弹簧：选中行滚入视野与胶囊同一参数驱动，避免瞬时滚动跳变
    private var scrollTargetY: CGFloat = 0
    private var scrollY: CGFloat = 0
    private var scrollVel: CGFloat = 0
    private var lastSpringTime: TimeInterval = 0
    private var springStiffness: CGFloat { SelectionPillConfig.stiffness }
    private var springDamping: CGFloat {
        2 * sqrt(springStiffness) * SelectionPillConfig.dampingRatio
    }

    /// 将共享选中胶囊移动到选中行：位置与高度均逐帧弹簧插值（连续动画），
    /// 目标行滚入视野也由同一弹簧驱动
    private func updateSelectionPill(animated: Bool) {
        let row = tableView.selectedRow
        guard row >= 0, row < filtered.count else {
            stopSpring()
            selectionPill.isHidden = true
            return
        }
        let rowRect = tableView.rect(ofRow: row)
        let target = rowRect.insetBy(
            dx: GlassRowView.pillHorizontalInset,
            dy: GlassRowView.pillVerticalInset)

        guard animated, !selectionPill.isHidden else {
            // 首次显示 / 窗口尺寸变化：直接就位
            stopSpring()
            selectionPill.frame = target
            selectionPill.isHidden = false
            return
        }

        // 滚动目标：目标行完整可见（最小滚动 + 8pt 余量）
        let visible = tableView.visibleRect
        let margin: CGFloat = 8
        var scrollTarget = visible.origin.y
        if rowRect.maxY > visible.maxY - margin {
            scrollTarget = rowRect.maxY + margin - visible.height
        } else if rowRect.minY < visible.origin.y + margin {
            scrollTarget = rowRect.minY - margin
        }
        let maxScroll = max(0, tableView.bounds.height - visible.height)
        scrollTargetY = min(max(scrollTarget, 0), maxScroll)

        if springTimer == nil {
            springY = selectionPill.frame.midY
            springH = selectionPill.frame.height
            springYVel = 0
            springHVel = 0
            scrollY = visible.origin.y
            scrollVel = 0
            lastSpringTime = CACurrentMediaTime()
            let timer = Timer(timeInterval: 1.0 / 120, repeats: true) { [weak self] _ in
                self?.springTick()
            }
            RunLoop.main.add(timer, forMode: .common)
            springTimer = timer
        }
        springTarget = target
    }

    private func stopSpring() {
        springTimer?.invalidate()
        springTimer = nil
    }

    /// 120Hz 弹簧积分：胶囊位置、高度与滚动同步过渡
    private func springTick() {
        let now = CACurrentMediaTime()
        let dt = CGFloat(min(max(now - lastSpringTime, 0.001), 1.0 / 30))
        lastSpringTime = now

        let targetY = springTarget.midY
        let targetH = springTarget.height
        springYVel += (springStiffness * (targetY - springY) - springDamping * springYVel) * dt
        springY += springYVel * dt
        springHVel += (springStiffness * (targetH - springH) - springDamping * springHVel) * dt
        springH += springHVel * dt
        scrollVel += (springStiffness * (scrollTargetY - scrollY) - springDamping * scrollVel) * dt
        scrollY += scrollVel * dt
        // 滚动与胶囊同一弹簧驱动，消除瞬时滚动的跳变
        tableView.scroll(NSPoint(x: 0, y: scrollY))

        let settled = abs(springY - targetY) < 0.1 && abs(springH - targetH) < 0.1
            && abs(springYVel) < 0.5 && abs(springHVel) < 0.5
            && abs(scrollY - scrollTargetY) < 0.1 && abs(scrollVel) < 0.5
        if settled {
            selectionPill.frame = springTarget
            tableView.scroll(NSPoint(x: 0, y: scrollTargetY))
            stopSpring()
            return
        }
        selectionPill.frame = NSRect(
            x: springTarget.minX,
            y: springY - springH / 2,
            width: springTarget.width,
            height: springH)
    }

    /// 搜索框输入时的按键拦截：↑↓ 移动列表选择，回车选用当前项，
    /// Esc 有内容时清空搜索、无内容时关闭面板
    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        switch commandSelector {
        case #selector(NSResponder.moveUp(_:)):
            moveSelection(-1)
            return true
        case #selector(NSResponder.moveDown(_:)):
            moveSelection(1)
            return true
        case #selector(NSResponder.insertNewline(_:)):
            pickSelected()
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            if searchField.stringValue.isEmpty {
                hide()
            } else {
                searchField.stringValue = ""
                query = ""
                reload()
            }
            return true
        default:
            return false
        }
    }

    private func deleteSelected() {
        let row = tableView.selectedRow
        guard row >= 0, row < filtered.count else { return }
        store.remove(ids: [filtered[row].id])
        reload()
    }

    @objc private func rowClicked(_ sender: NSTableView) {
        let row = sender.clickedRow
        guard row >= 0, row < filtered.count else { return }
        pick(filtered[row])
    }

    @objc private func searchTextChanged(_ notification: Notification) {
        query = searchField.stringValue
        reload()
    }

    @objc private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - 右键菜单

    @objc private func menuPick(_ sender: NSMenuItem) {
        if let item = representedItem(sender) { pick(item) }
    }

    @objc private func menuCopy(_ sender: NSMenuItem) {
        if let item = representedItem(sender) { onCopy?(item) }
    }

    @objc private func menuPin(_ sender: NSMenuItem) {
        if let item = representedItem(sender) {
            store.togglePin(id: item.id)
            reload()
        }
    }

    @objc private func menuDelete(_ sender: NSMenuItem) {
        if let item = representedItem(sender) {
            store.remove(ids: [item.id])
            reload()
        }
    }

    private func representedItem(_ sender: NSMenuItem) -> ClipboardItem? {
        guard let id = sender.representedObject as? UUID else { return nil }
        return store.item(with: id)
    }

    // MARK: - NSTableViewDataSource / Delegate

    func numberOfRows(in tableView: NSTableView) -> Int {
        filtered.count
    }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        guard row < filtered.count else { return 48 }
        let item = filtered[row]
        let availableWidth = tableView.bounds.width - HistoryCellView.imagePadding * 2
        if item.kind.isImage {
            let size = item.imagePreviewSize(
                maxWidth: availableWidth,
                maxHeight: HistoryCellView.imagePreviewMaxHeight(forAvailableWidth: availableWidth))
            return size.height + HistoryCellView.imagePadding * 2
        }
        return HistoryCellView.textRowHeight(for: item, maxWidth: availableWidth)
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let rowView = GlassRowView()
        rowView.showsSeparator = row < tableView.numberOfRows - 1
        return rowView
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = (tableView.makeView(withIdentifier: HistoryCellView.reuseID, owner: nil) as? HistoryCellView)
            ?? HistoryCellView()
        cell.configure(with: filtered[row], maxWidth: tableView.bounds.width - HistoryCellView.imagePadding * 2)
        return cell
    }

    // MARK: - NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let row = tableView.clickedRow
        guard row >= 0, row < filtered.count else { return }
        let item = filtered[row]

        func add(_ title: String, _ action: Selector) {
            let menuItem = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            menuItem.target = self
            menuItem.representedObject = item.id
        }

        add("复制并粘贴", #selector(menuPick(_:)))
        add("仅复制", #selector(menuCopy(_:)))
        menu.addItem(.separator())
        add(item.pinned ? "取消固定" : "固定", #selector(menuPin(_:)))
        add("删除", #selector(menuDelete(_:)))
    }
}
