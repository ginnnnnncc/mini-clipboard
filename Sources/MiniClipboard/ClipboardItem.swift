import AppKit

/// 剪贴板内容类型（只保留文本与图片，保持简单）
enum ClipKind: Equatable, Codable {
    case text(String)
    case png(Data)
    case tiff(Data)

    var isImage: Bool {
        if case .text = self { return false }
        return true
    }

    var byteCount: Int {
        switch self {
        case .text(let string): return string.utf8.count
        case .png(let data), .tiff(let data): return data.count
        }
    }
}

/// 一条历史记录
struct ClipboardItem: Identifiable, Codable {
    let id: UUID
    let kind: ClipKind
    let date: Date
    var pinned: Bool

    init(kind: ClipKind, pinned: Bool = false) {
        id = UUID()
        self.kind = kind
        self.date = Date()
        self.pinned = pinned
    }

    /// 列表显示文本：连续换行合并为一个、去除头尾空白（含换行），最多 500 字。
    /// 仅用于显示，复制/粘贴仍使用原始内容。
    var displayText: String {
        switch kind {
        case .text(let text):
            let normalized = text
                .replacingOccurrences(of: "\r\n", with: "\n")
                .replacingOccurrences(of: "\r", with: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let collapsed = normalized
                .components(separatedBy: "\n")
                .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                .joined(separator: "\n")
            return String(collapsed.prefix(500))
        case .png, .tiff:
            return ""
        }
    }

    /// 已解码图片缓存（避免行高重算、拖拽等路径反复解码造成卡顿）
    private static let imageCache: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.totalCostLimit = 256 * 1024 * 1024
        return cache
    }()

    /// 图片内容（用于预览展示，带缓存）
    var image: NSImage? {
        let key = id.uuidString as NSString
        if let cached = Self.imageCache.object(forKey: key) {
            return cached
        }
        let decoded: NSImage?
        switch kind {
        case .png(let data), .tiff(let data):
            decoded = NSImage(data: data)
        case .text:
            decoded = nil
        }
        if let decoded {
            Self.imageCache.setObject(decoded, forKey: key, cost: kind.byteCount)
        }
        return decoded
    }

    /// 按图片宽高比计算预览尺寸：在边界框内等比缩放、不放大
    func imagePreviewSize(maxWidth: CGFloat, maxHeight: CGFloat) -> NSSize {
        guard let image, image.size.width > 0, image.size.height > 0 else {
            return NSSize(width: maxHeight, height: maxHeight)
        }
        let scale = min(maxWidth / image.size.width, maxHeight / image.size.height, 1.0)
        return NSSize(
            width: (image.size.width * scale).rounded(),
            height: (image.size.height * scale).rounded())
    }

    /// 写回系统剪贴板
    func writeToPasteboard() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        switch kind {
        case .text(let text):
            pasteboard.setString(text, forType: .string)
        case .png(let data):
            pasteboard.setData(data, forType: .png)
            if let image = NSImage(data: data) {
                pasteboard.setData(image.tiffRepresentation, forType: .tiff)
            }
        case .tiff(let data):
            pasteboard.setData(data, forType: .tiff)
        }
    }
}
