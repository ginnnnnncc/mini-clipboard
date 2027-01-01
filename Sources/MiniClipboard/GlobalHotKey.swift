import Carbon.HIToolbox
import os

/// 基于 Carbon RegisterEventHotKey 的全局快捷键（支持运行时更换）
final class GlobalHotKey {
    private static let logger = Logger(subsystem: "com.gin.miniclipboard", category: "GlobalHotKey")
    private static let hotKeyID = EventHotKeyID(signature: OSType(0x434C_5042), id: 1)

    private var hotKeyRef: EventHotKeyRef?
    private let handler: () -> Void
    private(set) var keyCode: UInt32
    private(set) var modifiers: UInt32

    init(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        self.handler = handler
        self.keyCode = keyCode
        self.modifiers = modifiers
        installEventHandler()
        let ok = register()
        Self.logger.info("注册全局快捷键 keyCode=\(keyCode, privacy: .public) modifiers=\(modifiers, privacy: .public) 结果=\(ok ? "成功" : "失败", privacy: .public)")
    }

    /// 更换快捷键；注册失败（如组合被占用）时自动回滚并返回 false
    @discardableResult
    func update(keyCode newKeyCode: UInt32, modifiers newModifiers: UInt32) -> Bool {
        guard newKeyCode != keyCode || newModifiers != modifiers else { return true }
        let oldKeyCode = keyCode
        let oldModifiers = modifiers
        unregister()
        keyCode = newKeyCode
        modifiers = newModifiers
        if register() { return true }
        // 失败回滚到旧快捷键
        keyCode = oldKeyCode
        modifiers = oldModifiers
        register()
        return false
    }

    // MARK: - Private

    @discardableResult
    private func register() -> Bool {
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(keyCode, modifiers, Self.hotKeyID,
                                         GetApplicationEventTarget(), 0, &ref)
        guard status == noErr else { return false }
        hotKeyRef = ref
        return true
    }

    private func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        hotKeyRef = nil
    }

    private func installEventHandler() {
        let callback: EventHandlerUPP = { _, _, userData in
            guard let userData else { return noErr }
            let hotKey = Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue()
            hotKey.handler()
            return noErr
        }
        var specs = [EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                   eventKind: UInt32(kEventHotKeyPressed))]
        InstallEventHandler(GetApplicationEventTarget(), callback, 1, &specs,
                            Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    deinit {
        unregister()
    }
}
