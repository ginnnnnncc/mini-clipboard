import AppKit

/// 通过轮询 changeCount 监控系统剪贴板变化
final class ClipboardMonitor {
    private var timer: Timer?
    private var lastChangeCount = NSPasteboard.general.changeCount
    private let onCapture: (ClipKind) -> Void

    init(onCapture: @escaping (ClipKind) -> Void) {
        self.onCapture = onCapture
    }

    func start(interval: TimeInterval = 0.5) {
        stop()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.poll()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    /// 忽略当前已发生的变化（自己写回剪贴板后调用，避免重复记录）
    func ignoreNextChange() {
        lastChangeCount = NSPasteboard.general.changeCount
    }

    private func poll() {
        let pasteboard = NSPasteboard.general
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount

        if let kind = Self.read(from: pasteboard) {
            onCapture(kind)
        }
    }

    /// 从剪贴板读取文本或图片
    static func read(from pasteboard: NSPasteboard) -> ClipKind? {
        let types = pasteboard.types ?? []

        // 复制的文件（Finder）暂不支持，直接忽略
        if types.contains(.fileURL) { return nil }

        if types.contains(.string) {
            if let text = pasteboard.string(forType: .string), !text.isEmpty {
                return .text(text)
            }
        }
        if types.contains(.png), let data = pasteboard.data(forType: .png) {
            return .png(data)
        }
        if types.contains(.tiff), let data = pasteboard.data(forType: .tiff) {
            return .tiff(data)
        }
        return nil
    }
}
