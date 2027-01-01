import AppKit
import os

/// 行视图：原生列表样式 —— 悬浮/选中呈原生液态玻璃胶囊（NSGlassEffectView，
/// 选中时以强调色 tint 着色），行间始终绘制发丝分割线
final class GlassRowView: NSTableRowView {
    private static let logger = Logger(subsystem: "com.gin.miniclipboard", category: "Row")
    /// 胶囊内边距（悬浮/点击热区 = 胶囊实际区域）
    static let pillHorizontalInset: CGFloat = 12
    static let pillVerticalInset: CGFloat = 6

    private var hoverArea: NSTrackingArea?
    private var isHovered = false
    /// 悬浮光效：白色渐变光晕（非玻璃；选中态由共享选中胶囊指示）
    private let hoverGlow = NSView()
    /// 最后一行不绘制分割线
    var showsSeparator = true

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        // 悬浮光效：光在底部，向上渐隐（顶部与背景完全融合）
        let gradient = CAGradientLayer()
        gradient.colors = [
            NSColor.white.withAlphaComponent(0.16).cgColor,
            NSColor.white.withAlphaComponent(0.0).cgColor,
        ]
        gradient.locations = [0, 1]
        gradient.cornerRadius = 10
        hoverGlow.layer = gradient
        hoverGlow.wantsLayer = true
        hoverGlow.translatesAutoresizingMaskIntoConstraints = false
        addSubview(hoverGlow)
        NSLayoutConstraint.activate([
            hoverGlow.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Self.pillHorizontalInset),
            hoverGlow.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Self.pillHorizontalInset),
            hoverGlow.topAnchor.constraint(equalTo: topAnchor, constant: Self.pillVerticalInset),
            hoverGlow.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Self.pillVerticalInset),
        ])
        hoverGlow.isHidden = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 选中效果由自定义玻璃胶囊呈现：禁止系统在选中且窗口激活时
    /// 将行内文字按强调背景样式渲染为白色
    override var interiorBackgroundStyle: NSView.BackgroundStyle {
        .normal
    }

    /// 悬浮：光效；选中：由共享选中胶囊指示
    private func updateGlassPill() {
        hoverGlow.isHidden = !isHovered
    }

    /// 胶囊实际区域（与胶囊约束一致）
    private var pillRect: NSRect {
        bounds.insetBy(dx: Self.pillHorizontalInset, dy: Self.pillVerticalInset)
    }

    /// 仅胶囊区域内响应行交互；胶囊外为空白区，不选中也不触发悬浮
    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard pillRect.contains(point) else {
            if isHovered {
                isHovered = false
                updateGlassPill()
            }
            return
        }
        super.mouseDown(with: event)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea {
            removeTrackingArea(hoverArea)
        }
        // 悬浮热区 = 胶囊实际区域（不用 .inVisibleRect：其与内缩矩形在滚动视图中
        // 会导致热区偏移；追踪区域本身随视图移动，无需该选项）
        let area = NSTrackingArea(
            rect: pillRect,
            options: [.mouseEnteredAndExited, .activeAlways],
            owner: self,
            userInfo: nil)
        addTrackingArea(area)
        hoverArea = area
        // 移除旧热区不会触发 mouseExited：滚动时列表从光标下扫过的行会残留悬浮态，
        // 重建热区后按光标当前位置重算一次
        recomputeHoverFromCursor()
    }

    /// 依据光标实时位置（屏幕坐标）重算悬浮态
    private func recomputeHoverFromCursor() {
        guard let window else { return }
        let pillOnScreen = window.convertToScreen(convert(pillRect, to: nil))
        let hovered = !inLiveResize && pillOnScreen.contains(NSEvent.mouseLocation)
        if hovered != isHovered {
            isHovered = hovered
            updateGlassPill()
        }
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        updateTrackingAreas()
    }

    override func mouseEntered(with event: NSEvent) {
        // 拖拽调整面板大小时不触发悬浮，避免误触
        guard !inLiveResize else { return }
        // 以事件坐标精确校验：仅光标真正位于胶囊区域内才显示悬浮
        let point = convert(event.locationInWindow, from: nil)
        let contained = pillRect.contains(point)
        Self.logger.debug("hover enter contained=\(contained) point=\(point.x, format: .fixed(precision: 1)),\(point.y, format: .fixed(precision: 1))")
        guard contained else { return }
        isHovered = true
        updateGlassPill()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        updateGlassPill()
    }

    override func draw(_ dirtyRect: NSRect) {
        // 行间发丝分割线（最后一行不绘制）
        guard showsSeparator else { return }
        let inset = Self.pillHorizontalInset + 4
        let separator = NSRect(x: inset, y: bounds.maxY - 0.5, width: bounds.width - inset * 2, height: 0.5)
        NSColor.separatorColor.withAlphaComponent(0.2).setFill()
        separator.fill()
    }

    // 选中态由玻璃胶囊呈现，屏蔽系统默认整行高亮
    override func drawSelection(in dirtyRect: NSRect) {}

    // 分割线由 draw() 自绘（带内边距），屏蔽系统默认分割线
    override func drawSeparator(in dirtyRect: NSRect) {}
}

/// 历史列表的一行：文本显示三行小字；图片以大图预览
final class HistoryCellView: NSTableCellView {
    static let reuseID = NSUserInterfaceItemIdentifier("HistoryCellView")

    /// 图片统一边距（上下左右一致）
    static let imagePadding: CGFloat = 16

    /// 文本统一边距（上下左右一致，与图片相同）
    static let textPadding: CGFloat = 16

    /// 胶囊内文本字号
    static let textFont = NSFont.systemFont(ofSize: 13)

    /// 文本行高：按实际换行行数计算（最多三行），上下各留 10pt
    static func textRowHeight(for item: ClipboardItem, maxWidth: CGFloat) -> CGFloat {
        let font = textFont
        let attributed = NSAttributedString(string: item.displayText, attributes: [.font: font])
        let bounds = attributed.boundingRect(
            with: CGSize(width: maxWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading])
        let cap = ceil(font.boundingRectForFont.height * 3)
        let textHeight = min(ceil(bounds.height), cap)
        return textHeight + textPadding * 2
    }

    /// 图片预览最大高度：随可用宽度响应式变化（112–200pt，限制胶囊最大高度）
    static func imagePreviewMaxHeight(forAvailableWidth width: CGFloat) -> CGFloat {
        min(max(width * 0.5, 112), 200)
    }

    private let textLabel = NSTextField(labelWithString: "")
    private let previewImageView = NSImageView()
    private var imageWidth: NSLayoutConstraint!
    private var imageHeight: NSLayoutConstraint!
    private var currentItem: ClipboardItem?
    private var lastWidth: CGFloat = 0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        identifier = Self.reuseID

        textLabel.font = Self.textFont
        textLabel.textColor = .labelColor
        textLabel.maximumNumberOfLines = 3
        textLabel.lineBreakMode = .byTruncatingTail
        textLabel.cell?.truncatesLastVisibleLine = true
        textLabel.cell?.wraps = true
        textLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(textLabel)

        previewImageView.imageScaling = .scaleProportionallyUpOrDown
        previewImageView.wantsLayer = true
        previewImageView.layer?.cornerRadius = 8
        previewImageView.layer?.masksToBounds = true
        previewImageView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(previewImageView)

        imageWidth = previewImageView.widthAnchor.constraint(equalToConstant: 112)
        imageHeight = previewImageView.heightAnchor.constraint(equalToConstant: 112)

        NSLayoutConstraint.activate([
            textLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Self.textPadding),
            textLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Self.textPadding),
            textLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            textLabel.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: Self.textPadding - 6),
            textLabel.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -(Self.textPadding - 6)),

            previewImageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            previewImageView.centerYAnchor.constraint(equalTo: centerYAnchor),
            imageWidth,
            imageHeight,
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 单元格宽度变化时（面板拖拽），实时重算图片预览尺寸
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        defer { lastWidth = newSize.width }
        guard let item = currentItem,
              item.kind.isImage,
              abs(newSize.width - lastWidth) > 0.5
        else { return }
        let availableWidth = newSize.width - Self.imagePadding * 2
        let size = item.imagePreviewSize(
            maxWidth: availableWidth,
            maxHeight: Self.imagePreviewMaxHeight(forAvailableWidth: availableWidth))
        imageWidth.constant = size.width
        imageHeight.constant = size.height
    }

    func configure(with item: ClipboardItem, maxWidth: CGFloat) {
        currentItem = item
        lastWidth = maxWidth + Self.imagePadding * 2
        if item.kind.isImage {
            textLabel.isHidden = true
            previewImageView.isHidden = false
            previewImageView.image = item.image
            // 按宽高比自适应缩放，最大高度随可用宽度响应式变化
            let size = item.imagePreviewSize(
                maxWidth: maxWidth,
                maxHeight: Self.imagePreviewMaxHeight(forAvailableWidth: maxWidth))
            imageWidth.constant = size.width
            imageHeight.constant = size.height
        } else {
            previewImageView.isHidden = true
            textLabel.isHidden = false
            textLabel.stringValue = item.displayText
        }
    }
}
