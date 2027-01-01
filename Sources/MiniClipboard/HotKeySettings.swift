import AppKit
import Carbon.HIToolbox

// MARK: - 快捷键配置持久化（UserDefaults）

enum HotKeyConfig {
    static let defaultKeyCode = UInt32(kVK_ANSI_V)
    static let defaultModifiers = UInt32(cmdKey | shiftKey)

    private static let keyCodeKey = "hotKeyCode"
    private static let modifiersKey = "hotKeyModifiers"

    static var keyCode: UInt32 {
        get { UInt32(UserDefaults.standard.integer(forKey: keyCodeKey)) }
        set { UserDefaults.standard.set(Int(newValue), forKey: keyCodeKey) }
    }

    static var modifiers: UInt32 {
        get { UInt32(UserDefaults.standard.integer(forKey: modifiersKey)) }
        set { UserDefaults.standard.set(Int(newValue), forKey: modifiersKey) }
    }

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            keyCodeKey: Int(defaultKeyCode),
            modifiersKey: Int(defaultModifiers),
        ])
    }
}

// MARK: - 快捷键格式化 / Carbon ⇄ Cocoa 修饰键转换

enum HotKeyFormatter {
    static func string(keyCode: UInt32, carbonModifiers: UInt32) -> String {
        var parts: [String] = []
        if carbonModifiers & UInt32(controlKey) != 0 { parts.append("⌃") }
        if carbonModifiers & UInt32(optionKey) != 0 { parts.append("⌥") }
        if carbonModifiers & UInt32(shiftKey) != 0 { parts.append("⇧") }
        if carbonModifiers & UInt32(cmdKey) != 0 { parts.append("⌘") }
        parts.append(displayString(for: keyCode))
        return parts.joined()
    }

    static func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        let mask = flags.intersection(.deviceIndependentFlagsMask)
        var result: UInt32 = 0
        if mask.contains(.command) { result |= UInt32(cmdKey) }
        if mask.contains(.shift) { result |= UInt32(shiftKey) }
        if mask.contains(.option) { result |= UInt32(optionKey) }
        if mask.contains(.control) { result |= UInt32(controlKey) }
        return result
    }

    static func cocoaModifiers(from carbon: UInt32) -> NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if carbon & UInt32(cmdKey) != 0 { flags.insert(.command) }
        if carbon & UInt32(shiftKey) != 0 { flags.insert(.shift) }
        if carbon & UInt32(optionKey) != 0 { flags.insert(.option) }
        if carbon & UInt32(controlKey) != 0 { flags.insert(.control) }
        return flags
    }

    static func isModifierKeyCode(_ code: UInt16) -> Bool {
        switch Int(code) {
        case kVK_Shift, kVK_RightShift, kVK_Control, kVK_RightControl,
             kVK_Option, kVK_RightOption, kVK_Command, kVK_RightCommand, kVK_Function:
            return true
        default:
            return false
        }
    }

    static func displayString(for keyCode: UInt32) -> String {
        switch Int(keyCode) {
        case kVK_ANSI_A: return "A"
        case kVK_ANSI_B: return "B"
        case kVK_ANSI_C: return "C"
        case kVK_ANSI_D: return "D"
        case kVK_ANSI_E: return "E"
        case kVK_ANSI_F: return "F"
        case kVK_ANSI_G: return "G"
        case kVK_ANSI_H: return "H"
        case kVK_ANSI_I: return "I"
        case kVK_ANSI_J: return "J"
        case kVK_ANSI_K: return "K"
        case kVK_ANSI_L: return "L"
        case kVK_ANSI_M: return "M"
        case kVK_ANSI_N: return "N"
        case kVK_ANSI_O: return "O"
        case kVK_ANSI_P: return "P"
        case kVK_ANSI_Q: return "Q"
        case kVK_ANSI_R: return "R"
        case kVK_ANSI_S: return "S"
        case kVK_ANSI_T: return "T"
        case kVK_ANSI_U: return "U"
        case kVK_ANSI_V: return "V"
        case kVK_ANSI_W: return "W"
        case kVK_ANSI_X: return "X"
        case kVK_ANSI_Y: return "Y"
        case kVK_ANSI_Z: return "Z"
        case kVK_ANSI_0: return "0"
        case kVK_ANSI_1: return "1"
        case kVK_ANSI_2: return "2"
        case kVK_ANSI_3: return "3"
        case kVK_ANSI_4: return "4"
        case kVK_ANSI_5: return "5"
        case kVK_ANSI_6: return "6"
        case kVK_ANSI_7: return "7"
        case kVK_ANSI_8: return "8"
        case kVK_ANSI_9: return "9"
        case kVK_ANSI_Equal: return "="
        case kVK_ANSI_Minus: return "-"
        case kVK_ANSI_Grave: return "`"
        case kVK_ANSI_LeftBracket: return "["
        case kVK_ANSI_RightBracket: return "]"
        case kVK_ANSI_Semicolon: return ";"
        case kVK_ANSI_Quote: return "'"
        case kVK_ANSI_Comma: return ","
        case kVK_ANSI_Period: return "."
        case kVK_ANSI_Slash: return "/"
        case kVK_ANSI_Backslash: return "\\"
        case kVK_Space: return "空格"
        case kVK_Return: return "回车"
        case kVK_Tab: return "Tab"
        case kVK_Delete: return "⌫"
        case kVK_ForwardDelete: return "⌦"
        case kVK_Escape: return "Esc"
        case kVK_LeftArrow: return "←"
        case kVK_RightArrow: return "→"
        case kVK_DownArrow: return "↓"
        case kVK_UpArrow: return "↑"
        case kVK_Home: return "Home"
        case kVK_End: return "End"
        case kVK_PageUp: return "PgUp"
        case kVK_PageDown: return "PgDn"
        case kVK_Help: return "Help"
        case kVK_F1: return "F1"
        case kVK_F2: return "F2"
        case kVK_F3: return "F3"
        case kVK_F4: return "F4"
        case kVK_F5: return "F5"
        case kVK_F6: return "F6"
        case kVK_F7: return "F7"
        case kVK_F8: return "F8"
        case kVK_F9: return "F9"
        case kVK_F10: return "F10"
        case kVK_F11: return "F11"
        case kVK_F12: return "F12"
        case kVK_ANSI_Keypad0: return "0"
        case kVK_ANSI_Keypad1: return "1"
        case kVK_ANSI_Keypad2: return "2"
        case kVK_ANSI_Keypad3: return "3"
        case kVK_ANSI_Keypad4: return "4"
        case kVK_ANSI_Keypad5: return "5"
        case kVK_ANSI_Keypad6: return "6"
        case kVK_ANSI_Keypad7: return "7"
        case kVK_ANSI_Keypad8: return "8"
        case kVK_ANSI_Keypad9: return "9"
        case kVK_ANSI_KeypadDecimal: return "."
        case kVK_ANSI_KeypadMultiply: return "*"
        case kVK_ANSI_KeypadPlus: return "+"
        case kVK_ANSI_KeypadClear: return "清除"
        case kVK_ANSI_KeypadDivide: return "/"
        case kVK_ANSI_KeypadEnter: return "↩"
        case kVK_ANSI_KeypadMinus: return "-"
        case kVK_ANSI_KeypadEquals: return "="
        default: return "键(\(keyCode))"
        }
    }
}

// MARK: - 快捷键录入控件

/// 液态玻璃快捷键录入胶囊：点击进入录入状态（强调色 tint），按下组合键后回调；
/// 需至少一个修饰键，Esc 取消录入；未录入时按 Esc 关闭设置窗口
final class HotKeyRecorderView: NSView {
    var onCapture: ((UInt32, UInt32) -> Bool)?
    var onCancel: (() -> Void)?
    /// 无修饰键的 ↑/↓ 转交演示区预览（带修饰键仍走快捷键录入）
    var onArrowUp: (() -> Void)?
    var onArrowDown: (() -> Void)?

    private let glass = NSGlassEffectView()
    private let label = NSTextField(labelWithString: "")
    private var recording = false

    override var acceptsFirstResponder: Bool { true }

    init() {
        super.init(frame: .zero)
        focusRingType = .none

        // 玻璃胶囊背景（44pt 高 → 22pt 圆角即胶囊形）
        glass.cornerRadius = 22
        glass.style = .regular
        if #available(macOS 27.0, *) {
            glass.effectIsInteractive = true
        }
        glass.translatesAutoresizingMaskIntoConstraints = false
        addSubview(glass)

        let row = NSView()
        row.translatesAutoresizingMaskIntoConstraints = false
        glass.contentView = row

        label.alignment = .center
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(label)

        NSLayoutConstraint.activate([
            glass.topAnchor.constraint(equalTo: topAnchor),
            glass.leadingAnchor.constraint(equalTo: leadingAnchor),
            glass.trailingAnchor.constraint(equalTo: trailingAnchor),
            glass.bottomAnchor.constraint(equalTo: bottomAnchor),

            row.topAnchor.constraint(equalTo: glass.topAnchor),
            row.leadingAnchor.constraint(equalTo: glass.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: glass.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: glass.bottomAnchor),

            label.centerXAnchor.constraint(equalTo: row.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            label.leadingAnchor.constraint(greaterThanOrEqualTo: row.leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(lessThanOrEqualTo: row.trailingAnchor, constant: -12),
        ])

        refresh()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func refresh() {
        recording = false
        glass.tintColor = nil
        label.textColor = .labelColor
        label.stringValue = HotKeyFormatter.string(keyCode: HotKeyConfig.keyCode,
                                                    carbonModifiers: HotKeyConfig.modifiers)
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        recording = true
        glass.tintColor = NSColor.controlAccentColor.withAlphaComponent(0.35)
        label.textColor = .labelColor
        label.stringValue = "按下新组合键…（Esc 取消）"
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) {
            if recording {
                refresh()
            } else {
                onCancel?()
            }
            return
        }
        // 无修饰键的上下键转交演示区（纯方向键不能构成快捷键）
        if HotKeyFormatter.carbonModifiers(from: event.modifierFlags) == 0 {
            switch event.keyCode {
            case UInt16(kVK_UpArrow):
                onArrowUp?()
                return
            case UInt16(kVK_DownArrow):
                onArrowDown?()
                return
            default:
                break
            }
        }
        let modifiers = HotKeyFormatter.carbonModifiers(from: event.modifierFlags)
        if modifiers == 0 || HotKeyFormatter.isModifierKeyCode(event.keyCode) {
            NSSound.beep()
            return
        }
        let keyCode = UInt32(event.keyCode)
        if onCapture?(keyCode, modifiers) == true {
            refresh()
        } else {
            // 保持录入状态，可直接重试
            label.stringValue = "注册失败（组合可能被占用），请重试"
        }
    }
}

// MARK: - 液态玻璃按钮

/// 液态玻璃胶囊按钮：悬浮时强调色 tint，点击回调
final class GlassPillButton: NSView {
    var onClick: (() -> Void)?

    private let glass = NSGlassEffectView()
    private let label = NSTextField(labelWithString: "")
    private var hoverArea: NSTrackingArea?
    private var isHovered = false {
        didSet { updateTint() }
    }

    init(title: String) {
        super.init(frame: .zero)

        // 玻璃胶囊背景（32pt 高 → 16pt 圆角即胶囊形）
        glass.cornerRadius = 16
        glass.style = .regular
        if #available(macOS 27.0, *) {
            glass.effectIsInteractive = true
        }
        glass.translatesAutoresizingMaskIntoConstraints = false
        addSubview(glass)

        let row = NSView()
        row.translatesAutoresizingMaskIntoConstraints = false
        glass.contentView = row

        label.stringValue = title
        label.alignment = .center
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(label)

        NSLayoutConstraint.activate([
            glass.topAnchor.constraint(equalTo: topAnchor),
            glass.leadingAnchor.constraint(equalTo: leadingAnchor),
            glass.trailingAnchor.constraint(equalTo: trailingAnchor),
            glass.bottomAnchor.constraint(equalTo: bottomAnchor),

            row.topAnchor.constraint(equalTo: glass.topAnchor),
            row.leadingAnchor.constraint(equalTo: glass.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: glass.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: glass.bottomAnchor),

            label.centerXAnchor.constraint(equalTo: row.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            label.leadingAnchor.constraint(greaterThanOrEqualTo: row.leadingAnchor, constant: 10),
            label.trailingAnchor.constraint(lessThanOrEqualTo: row.trailingAnchor, constant: -10),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func updateTint() {
        glass.tintColor = isHovered
            ? NSColor.controlAccentColor.withAlphaComponent(0.35)
            : nil
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea {
            removeTrackingArea(hoverArea)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways],
            owner: self,
            userInfo: nil)
        addTrackingArea(area)
        hoverArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard bounds.contains(point) else { return }
        isHovered = true
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
    }

    override func mouseDown(with event: NSEvent) {
        onClick?()
    }
}

// MARK: - 弹簧动画演示

/// 仿主列表的上下选择切换演示：三条可变行高的示例条目（1/3/2 行文本），
/// 选中胶囊在行间垂直弹簧移动（位置与高度同步过渡），
/// 每帧读取当前参数（拖动滑杆实时改变手感）。
/// 点击演示区仅聚焦（不播放动画），聚焦后可用 ↑/↓ 切换选中行。
final class SpringDemoView: NSView {
    private let pill = NSGlassEffectView()
    private var rowLabels: [NSTextField] = []
    private var timer: Timer?
    // 弹簧状态：胶囊中心 y 与高度
    private var midY: CGFloat = 0
    private var h: CGFloat = 0
    private var midYVel: CGFloat = 0
    private var hVel: CGFloat = 0
    private var targetRect: NSRect = .zero
    private var lastTime: TimeInterval = 0
    private var rowIndex = 0

    /// 与主列表胶囊几何一致
    private let pillInsetX: CGFloat = 12
    private let pillInsetY: CGFloat = 6
    private let lineHeight: CGFloat = 14
    private let rowPadding: CGFloat = 10

    /// 各条目内容与行数（行高可变，展示高度弹簧过渡）
    private let samples: [(text: String, lines: Int)] = [
        ("单行文本：复制后自动置顶显示在列表最上方", 1),
        ("多行文本第一行，行高按实际行数自适应\n第二行：点击条目或按回车即可粘贴到当前应用\n第三行：右键菜单可固定或删除该条记录", 3),
        ("两行文本条目，展示可变行高\n第二行：选中胶囊的高度也会弹簧过渡", 2),
    ]

    private var rowCount: Int { samples.count }
    private var rowHeights: [CGFloat] { samples.map { CGFloat($0.lines) * lineHeight + rowPadding * 2 } }
    private func rowTop(_ index: Int) -> CGFloat {
        rowHeights[0..<index].reduce(0, +)
    }
    private func pillRect(forRow index: Int) -> NSRect {
        NSRect(
            x: pillInsetX,
            y: rowTop(index) + pillInsetY,
            width: max(bounds.width - pillInsetX * 2, 0),
            height: rowHeights[index] - pillInsetY * 2)
    }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        pill.style = .clear
        pill.cornerRadius = 10
        addSubview(pill)

        for sample in samples {
            let label = NSTextField(labelWithString: sample.text)
            label.font = .systemFont(ofSize: 11)
            label.textColor = .secondaryLabelColor
            label.lineBreakMode = .byTruncatingTail
            label.cell?.truncatesLastVisibleLine = true
            label.cell?.wraps = false
            addSubview(label)
            rowLabels.append(label)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 播放一次：循环切换到下一行（滑杆调整时触发）
    func bounce() {
        springToRow((rowIndex + 1) % rowCount)
    }

    /// 外部触发：上下移动选中行（边界截止），无需聚焦即可键盘预览
    func moveSelection(_ delta: Int) {
        let index = min(max(rowIndex + delta, 0), rowCount - 1)
        if index != rowIndex {
            springToRow(index)
        }
    }

    /// 弹簧移动到指定行（动画中仅更新目标，速度连续衔接）
    private func springToRow(_ index: Int) {
        rowIndex = index
        targetRect = pillRect(forRow: index)
        guard timer == nil else { return }
        lastTime = CACurrentMediaTime()
        let t = Timer(timeInterval: 1.0 / 120, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        let now = CACurrentMediaTime()
        let dt = CGFloat(min(max(now - lastTime, 0.001), 1.0 / 30))
        lastTime = now
        // 每帧读取当前配置：拖动滑杆时运行中的动画即时变化
        let config = HistoryPanelController.SelectionPillConfig.self
        let k = config.stiffness
        let c = 2 * sqrt(k) * config.dampingRatio
        let targetMid = targetRect.midY
        let targetH = targetRect.height
        midYVel += (k * (targetMid - midY) - c * midYVel) * dt
        midY += midYVel * dt
        hVel += (k * (targetH - h) - c * hVel) * dt
        h += hVel * dt
        if abs(midY - targetMid) < 0.1 && abs(h - targetH) < 0.1
            && abs(midYVel) < 0.5 && abs(hVel) < 0.5 {
            pill.frame = targetRect
            timer?.invalidate()
            timer = nil
            return
        }
        pill.frame = NSRect(
            x: targetRect.minX,
            y: midY - h / 2,
            width: targetRect.width,
            height: h)
    }

    /// 点击仅聚焦演示区，不播放动画
    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
    }

    /// 聚焦后 ↑/↓ 切换选中行（与主列表一致，边界截止）
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case UInt16(kVK_UpArrow):
            moveSelection(-1)
        case UInt16(kVK_DownArrow):
            moveSelection(1)
        default:
            super.keyDown(with: event)
        }
    }

    override func layout() {
        super.layout()
        let labelX = pillInsetX + 8
        let labelWidth = max(bounds.width - labelX * 2, 0)
        for (i, label) in rowLabels.enumerated() {
            let labelHeight = CGFloat(samples[i].lines) * lineHeight
            label.frame = NSRect(
                x: labelX,
                y: rowTop(i) + rowPadding,
                width: labelWidth,
                height: labelHeight)
        }
        let rect = pillRect(forRow: timer == nil ? rowIndex : rowIndex)
        if timer == nil {
            pill.frame = rect
            midY = rect.midY
            h = rect.height
            targetRect = rect
        } else {
            pill.frame.size.width = rect.width
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        // 行间发丝分割线（与主列表同款）
        for i in 1..<rowCount {
            let separator = NSRect(
                x: pillInsetX + 4,
                y: rowTop(i) - 0.5,
                width: bounds.width - (pillInsetX + 4) * 2,
                height: 0.5)
            NSColor.separatorColor.withAlphaComponent(0.2).setFill()
            separator.fill()
        }
    }
}

// MARK: - 快捷键设置窗口

final class HotKeySettingsController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let recorder = HotKeyRecorderView()
    private let hintLabel = NSTextField(labelWithString: "")
    private let durationSlider = NSSlider()
    private let durationValueLabel = NSTextField(labelWithString: "")
    private let overshootSlider = NSSlider()
    private let overshootValueLabel = NSTextField(labelWithString: "")
    private let demoView = SpringDemoView()
    private let onApply: (UInt32, UInt32) -> Bool

    init(onApply: @escaping (UInt32, UInt32) -> Bool) {
        self.onApply = onApply

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 500),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false)

        super.init()

        window.title = "自定义选项"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.delegate = self

        recorder.onCapture = { [weak self] keyCode, modifiers in
            self?.onApply(keyCode, modifiers) ?? false
        }
        recorder.onCancel = { [weak self] in
            self?.window.orderOut(nil)
        }
        // 无修饰键 ↑/↓ 直接预览演示区（无需先点击聚焦）
        recorder.onArrowUp = { [weak self] in
            self?.demoView.moveSelection(-1)
        }
        recorder.onArrowDown = { [weak self] in
            self?.demoView.moveSelection(1)
        }

        buildUI()
    }

    func show() {
        recorder.refresh()
        refreshAnimControls()
        NSApp.activate(ignoringOtherApps: true)
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(recorder)
    }

    /// 失焦自动关闭：点击其他窗口 / 切换 App 时收起设置窗口
    func windowDidResignKey(_ notification: Notification) {
        window.orderOut(nil)
    }

    private func buildUI() {
        guard let windowContent = window.contentView else { return }

        // 原生液态玻璃窗口背景（与主面板同款，窗口较小用更小的圆角）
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

        let hotkeySectionLabel = NSTextField(labelWithString: "显示 / 隐藏快捷键")
        hotkeySectionLabel.font = .systemFont(ofSize: 12, weight: .medium)
        hotkeySectionLabel.textColor = .secondaryLabelColor

        hintLabel.stringValue = "点击胶囊后按下新组合键（需至少一个修饰键 ⌘⌥⌃⇧），按 Esc 取消"
        hintLabel.font = .systemFont(ofSize: 11)
        hintLabel.textColor = .secondaryLabelColor

        let sectionSeparator = NSBox()
        sectionSeparator.boxType = .separator

        let animSectionLabel = NSTextField(labelWithString: "选中动画")
        animSectionLabel.font = .systemFont(ofSize: 12, weight: .medium)
        animSectionLabel.textColor = .secondaryLabelColor

        let durationLabel = NSTextField(labelWithString: "回稳时长")
        durationLabel.font = .systemFont(ofSize: 12)
        configureAnimSlider(durationSlider, action: #selector(durationChanged(_:)))
        durationValueLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        durationValueLabel.textColor = .secondaryLabelColor
        durationValueLabel.alignment = .right

        let overshootLabel = NSTextField(labelWithString: "过冲幅度")
        overshootLabel.font = .systemFont(ofSize: 12)
        configureAnimSlider(overshootSlider, action: #selector(overshootChanged(_:)))
        overshootValueLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        overshootValueLabel.textColor = .secondaryLabelColor
        overshootValueLabel.alignment = .right

        refreshAnimControls()

        let demoSectionLabel = NSTextField(labelWithString: "效果演示")
        demoSectionLabel.font = .systemFont(ofSize: 12, weight: .medium)
        demoSectionLabel.textColor = .secondaryLabelColor

        let demoHintLabel = NSTextField(labelWithString: "可用 ↑/↓ 键切换预览")
        demoHintLabel.font = .systemFont(ofSize: 10)
        demoHintLabel.textColor = .tertiaryLabelColor

        let resetButton = GlassPillButton(title: "恢复默认")
        resetButton.onClick = { [weak self] in
            guard let self else { return }
            if self.onApply(HotKeyConfig.defaultKeyCode, HotKeyConfig.defaultModifiers) {
                self.recorder.refresh()
                let config = HistoryPanelController.SelectionPillConfig.self
                config.setDuration(config.defaultDuration)
                config.setOvershoot(config.defaultOvershoot)
                self.refreshAnimControls()
            } else {
                NSSound.beep()
            }
        }

        [hotkeySectionLabel, recorder, hintLabel, sectionSeparator,
         animSectionLabel, durationLabel, durationSlider, durationValueLabel,
         overshootLabel, overshootSlider, overshootValueLabel,
         demoSectionLabel, demoView, demoHintLabel, resetButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview($0)
        }

        NSLayoutConstraint.activate([
            hotkeySectionLabel.topAnchor.constraint(equalTo: content.topAnchor, constant: 22),
            hotkeySectionLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            hotkeySectionLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),

            recorder.topAnchor.constraint(equalTo: hotkeySectionLabel.bottomAnchor, constant: 10),
            recorder.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            recorder.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            recorder.heightAnchor.constraint(equalToConstant: 44),

            hintLabel.topAnchor.constraint(equalTo: recorder.bottomAnchor, constant: 8),
            hintLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            hintLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),

            sectionSeparator.topAnchor.constraint(equalTo: hintLabel.bottomAnchor, constant: 14),
            sectionSeparator.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            sectionSeparator.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),

            animSectionLabel.topAnchor.constraint(equalTo: sectionSeparator.bottomAnchor, constant: 14),
            animSectionLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),

            durationLabel.topAnchor.constraint(equalTo: animSectionLabel.bottomAnchor, constant: 10),
            durationLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            durationLabel.widthAnchor.constraint(equalToConstant: 64),
            durationSlider.centerYAnchor.constraint(equalTo: durationLabel.centerYAnchor),
            durationSlider.leadingAnchor.constraint(equalTo: durationLabel.trailingAnchor, constant: 8),
            durationSlider.trailingAnchor.constraint(equalTo: durationValueLabel.leadingAnchor, constant: -8),
            durationValueLabel.centerYAnchor.constraint(equalTo: durationLabel.centerYAnchor),
            durationValueLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            durationValueLabel.widthAnchor.constraint(equalToConstant: 56),

            overshootLabel.topAnchor.constraint(equalTo: durationLabel.bottomAnchor, constant: 10),
            overshootLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            overshootLabel.widthAnchor.constraint(equalToConstant: 64),
            overshootSlider.centerYAnchor.constraint(equalTo: overshootLabel.centerYAnchor),
            overshootSlider.leadingAnchor.constraint(equalTo: overshootLabel.trailingAnchor, constant: 8),
            overshootSlider.trailingAnchor.constraint(equalTo: overshootValueLabel.leadingAnchor, constant: -8),
            overshootValueLabel.centerYAnchor.constraint(equalTo: overshootLabel.centerYAnchor),
            overshootValueLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            overshootValueLabel.widthAnchor.constraint(equalToConstant: 56),

            // 实时演示：可变行高（1/3/2 行文本 → 34+62+48）
            demoSectionLabel.topAnchor.constraint(equalTo: overshootLabel.bottomAnchor, constant: 14),
            demoSectionLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),

            demoView.topAnchor.constraint(equalTo: demoSectionLabel.bottomAnchor, constant: 8),
            // 占满窗口宽度（胶囊/文字内缩与主列表一致）
            demoView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            demoView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            demoView.heightAnchor.constraint(equalToConstant: 144),

            demoHintLabel.topAnchor.constraint(equalTo: demoView.bottomAnchor, constant: 6),
            demoHintLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            demoHintLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),

            resetButton.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -22),
            resetButton.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            resetButton.heightAnchor.constraint(equalToConstant: 32),
            resetButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 72),
        ])
    }

    /// 动画滑杆通用样式（即时生效）
    private func configureAnimSlider(_ slider: NSSlider, action: Selector) {
        slider.target = self
        slider.action = action
        slider.controlSize = .small
    }

    /// 按当前配置刷新滑杆与数值显示
    private func refreshAnimControls() {
        let config = HistoryPanelController.SelectionPillConfig.self
        durationSlider.minValue = 0.2
        durationSlider.maxValue = 1.2
        durationSlider.doubleValue = config.duration
        durationValueLabel.stringValue = String(format: "%.2f 秒", config.duration)

        overshootSlider.minValue = 0
        overshootSlider.maxValue = 0.5
        overshootSlider.doubleValue = config.overshoot
        overshootValueLabel.stringValue = String(format: "%.0f%%", config.overshoot * 100)
    }

    @objc private func durationChanged(_ sender: NSSlider) {
        HistoryPanelController.SelectionPillConfig.setDuration(sender.doubleValue)
        durationValueLabel.stringValue = String(format: "%.2f 秒", sender.doubleValue)
        demoView.bounce()
    }

    @objc private func overshootChanged(_ sender: NSSlider) {
        HistoryPanelController.SelectionPillConfig.setOvershoot(sender.doubleValue)
        overshootValueLabel.stringValue = String(format: "%.0f%%", sender.doubleValue * 100)
        demoView.bounce()
    }
}
