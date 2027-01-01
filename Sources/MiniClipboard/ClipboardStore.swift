import Foundation
import os

/// 持久化开关（UserDefaults）
enum PersistenceConfig {
    static let key = "historyPersistenceEnabled"

    static var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: key) }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [key: true])
    }
}

/// 历史记录仓库：内存 + 可选磁盘持久化（JSON，防抖写入）
final class ClipboardStore {
    private static let logger = Logger(subsystem: "com.gin.miniclipboard", category: "Store")

    private(set) var items: [ClipboardItem] = []
    private let maxCount: Int
    private var saveWorkItem: DispatchWorkItem?

    init(maxCount: Int = 100) {
        self.maxCount = maxCount
    }

    // MARK: - 磁盘持久化

    private static var historyFileURL: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let appDir = dir.appendingPathComponent("MiniClipboard", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
            return appDir.appendingPathComponent("history.json")
        } catch {
            logger.error("创建持久化目录失败: \(error.localizedDescription)")
            return nil
        }
    }

    /// 启动时从磁盘恢复历史（持久化开启时）
    func loadFromDisk() {
        guard PersistenceConfig.isEnabled, let url = Self.historyFileURL else { return }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode([ClipboardItem].self, from: data)
            items = Array(decoded.prefix(maxCount))
            Self.logger.info("已恢复 \(self.items.count) 条历史记录")
        } catch CocoaError.fileReadNoSuchFile {
            // 首次运行无文件，忽略
        } catch {
            Self.logger.error("恢复历史记录失败: \(error.localizedDescription)")
        }
    }

    /// 防抖保存：停止复制 1 秒后落盘，避免高频写入
    func scheduleSave() {
        guard PersistenceConfig.isEnabled else { return }
        saveWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.saveToDisk()
        }
        saveWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    private func saveToDisk() {
        guard let url = Self.historyFileURL else { return }
        do {
            let data = try JSONEncoder().encode(items)
            try data.write(to: url, options: .atomic)
        } catch {
            Self.logger.error("保存历史记录失败: \(error.localizedDescription)")
        }
    }

    /// 关闭持久化时清除磁盘数据
    func deletePersistedHistory() {
        saveWorkItem?.cancel()
        saveWorkItem = nil
        guard let url = Self.historyFileURL else { return }
        try? FileManager.default.removeItem(at: url)
        Self.logger.info("已清除持久化的历史记录")
    }

    // MARK: - 内存操作（变更后自动安排持久化）

    /// 新增一条记录；内容与已有条目相同时去重并置顶（保留固定状态）
    @discardableResult
    func add(_ kind: ClipKind) -> Bool {
        if let index = items.firstIndex(where: { $0.kind == kind }) {
            let pinned = items[index].pinned
            items.remove(at: index)
            items.insert(ClipboardItem(kind: kind, pinned: pinned), at: 0)
        } else {
            items.insert(ClipboardItem(kind: kind), at: 0)
            if items.count > maxCount {
                items.removeLast(items.count - maxCount)
            }
        }
        scheduleSave()
        return true
    }

    func remove(ids: [UUID]) {
        let idSet = Set(ids)
        items.removeAll { idSet.contains($0.id) }
        scheduleSave()
    }

    func togglePin(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].pinned.toggle()
        scheduleSave()
    }

    /// 清空未固定的记录
    func clearUnpinned() {
        items.removeAll { !$0.pinned }
        scheduleSave()
    }

    func item(with id: UUID) -> ClipboardItem? {
        items.first { $0.id == id }
    }

    /// 演示模式：整体替换内容（不触发持久化），结束后用备份恢复
    func replaceItemsForDemo(_ newItems: [ClipboardItem]) {
        saveWorkItem?.cancel()
        saveWorkItem = nil
        items = newItems
    }
}
