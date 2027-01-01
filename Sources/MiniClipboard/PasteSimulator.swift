import ApplicationServices
import CoreGraphics

/// 向“当前活跃的 App”模拟一次 ⌘V（需要辅助功能权限）
enum PasteSimulator {
    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    static func paste() {
        guard AXIsProcessTrusted() else { return }

        let source = CGEventSource(stateID: .combinedSessionState)
        guard
            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true),
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
        else { return }

        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }
}
