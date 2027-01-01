<p align="center"><img src="Assets/icon.png" width="160" alt="MiniClipboard 图标"></p>

# MiniClipboard 简易剪贴板

参考 Windows「Win + V」的 macOS 剪贴板历史工具：全局快捷键呼出、自动粘贴，原生液态玻璃 UI。

## 演示

<p align="center"><img src="Assets/demo.gif?v=2" width="360" alt="功能演示"></p>

## 下载安装

从 [Releases](../../releases) 下载 `MiniClipboard-v1.0.0.zip`：

1. 解压后将 `MiniClipboard.app` 拖入 `/Applications`
2. 首次打开：**右键点击 → 「打开」**（应用为本地自签名、未经 Apple 公证），或先执行 `xattr -cr /Applications/MiniClipboard.app`
3. 授予「辅助功能」权限后即可自动粘贴（见下文）

系统要求：**macOS 26+**，**Apple Silicon（arm64）**。

## 功能

- 自动记录复制过的**文本 / 图片**（最多 100 条，内容自动去重置顶），可开启**持久化**（重启保留历史）
- 全局快捷键 **⌘⇧V** 呼出 / 隐藏历史面板（非激活面板，不抢当前 App 焦点）
- **快捷键可自定义**：菜单栏图标 → 「自定义选项…」，点击胶囊录入新组合键（需至少一个修饰键），设置持久保存
- 点击条目 / 选中后按 `Enter`：写回剪贴板，并自动向当前 App 的输入框模拟一次 **⌘V**（需辅助功能权限）
- **失去焦点自动隐藏**：点击其他 App / 切换窗口时面板自动关闭
- **液态玻璃样式**：面板背景、搜索框为原生 `NSGlassEffectView` 液态玻璃；行悬浮为光效、选中为清玻璃胶囊，选中切换带 iOS 风格弹簧动画（时长 / 过冲可在设置中调节）；行间发丝分割线；macOS 27+ 玻璃启用交互反馈（`effectIsInteractive`）
- 列表极简：文本条目按实际行数动态行高（最多三行），图片条目按宽高比自适应预览
- 右键条目：复制并粘贴 / 仅复制 / 固定 / 删除
- 顶部搜索框实时过滤，打开即聚焦可直接输入；`↑↓` 移动选择、`Enter` 选用、`Delete` 删除、`Esc` 清空搜索 / 关闭
- 菜单栏图标：显示/隐藏、自定义选项、持久化历史开关、清空历史（固定项保留）、退出
- 未授权自动粘贴时，面板底部显示提示条，可一键跳转授权页

## 环境要求

- macOS 26+（原生液态玻璃）
- Apple Silicon（Release 包为 arm64）
- Swift 5.9+（Xcode Command Line Tools，源码构建）

## 构建与运行

```bash
cd MiniClipboard
swift build -c release
.build/release/MiniClipboard
```

开发调试：`swift run`

## 打包安装到 /Applications

```bash
./Packaging/make-app.sh            # 编译 + 打包 .app + 安装到 /Applications
./Packaging/make-app.sh ~/Applications   # 或安装到其他目录
```

脚本会自动生成/复用 `Assets/AppIcon.icns` 图标并做 ad-hoc 签名。卸载：直接删除 `MiniClipboard.app`。

## 自动粘贴授权

模拟 ⌘V 需要辅助功能权限：

**系统设置 → 隐私与安全性 → 辅助功能** → 勾选 `MiniClipboard.app`。

- 面板可见时会每秒自动检测授权状态，授权生效后底部提示条**立即消失**，无需重启应用
- 应用使用本地自签名证书 `MiniClipboard Local` 打包，**授权一次后更新版本不会失效**；若之前授权过旧版本，请先删除列表中旧的 MiniClipboard 条目再重新添加

## 常用改动

| 配置             | 位置                                                                                                                                                   |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 全局快捷键       | 菜单栏「自定义选项…」设置界面（持久化到 UserDefaults），默认值见 `HotKeyConfig`                                                                     |
| 历史条数上限     | `AppDelegate.swift` 中 `ClipboardStore(maxCount:)`                                                                                                 |
| 轮询间隔         | `ClipboardMonitor.start(interval:)`                                                                                                                  |
| 图片预览大小     | `HistoryCellView.imagePreviewMaxHeight`（宽度按面板宽度与图片宽高比自适应，不放大）                                                                  |
| 选中胶囊弹簧动画 | 「自定义选项…」窗口中「选中动画」滑杆（回稳时长 / 过冲幅度），即时生效                                                                                |
| 历史持久化       | 菜单栏「持久化历史记录」开关（默认开启）；数据存于 `~/Library/Application Support/MiniClipboard/history.json`，防抖 1 秒落盘，关闭开关即清除磁盘数据 |

## 说明

- 历史默认**持久化**保存（菜单栏「持久化历史记录」可关闭，关闭后仅存内存、退出即清空）
- 复制的文件（Finder 文件对象）暂不支持记录
