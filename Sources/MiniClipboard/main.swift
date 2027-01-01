import AppKit

// 入口：以“附件”模式运行（无 Dock 图标），常驻菜单栏
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
