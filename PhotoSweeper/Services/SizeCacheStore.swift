import Foundation

/// 单条资源体积缓存
struct AssetSizeEntry: Codable {
    var byteSize: Int64
    var isEstimated: Bool
    var updatedAt: Date
}

/// 文件大小本地缓存。
/// 落盘位置：Application Support/PhotoSweeper/asset-sizes.json
/// 键为 `PHAsset.localIdentifier`，用于二次启动时跳过已扫描资源的体积读取。
final class SizeCacheStore: @unchecked Sendable {

    static let shared = SizeCacheStore()

    private let queue = DispatchQueue(label: "com.local.photosweeper.sizecache", qos: .utility)
    private var entries: [String: AssetSizeEntry] = [:]
    private let fileURL: URL
    private var pendingSave: DispatchWorkItem?

    private init() {
        let manager = FileManager.default
        let base = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? manager.temporaryDirectory
        let directory = base.appendingPathComponent("PhotoSweeper", isDirectory: true)
        try? manager.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = directory.appendingPathComponent("asset-sizes.json")
        loadFromDisk()
    }

    // MARK: - 只读查询

    var cacheFileURL: URL { fileURL }

    var count: Int {
        queue.sync { entries.count }
    }

    func snapshot() -> [String: AssetSizeEntry] {
        queue.sync { entries }
    }

    func entry(for identifier: String) -> AssetSizeEntry? {
        queue.sync { entries[identifier] }
    }

    // MARK: - 写入

    func upsert(_ newEntries: [String: AssetSizeEntry]) {
        guard !newEntries.isEmpty else { return }
        queue.async {
            self.entries.merge(newEntries) { _, new in new }
            self.scheduleSaveLocked()
        }
    }

    func remove(identifiers: [String]) {
        guard !identifiers.isEmpty else { return }
        queue.async {
            for identifier in identifiers {
                self.entries.removeValue(forKey: identifier)
            }
            self.scheduleSaveLocked()
        }
    }

    /// 立即刷盘（扫描完成时调用）
    func flush() {
        queue.sync {
            pendingSave?.cancel()
            pendingSave = nil
            writeToDiskLocked()
        }
    }

    /// 清空缓存（同时删除磁盘文件）
    func clear() {
        queue.sync {
            pendingSave?.cancel()
            pendingSave = nil
            entries.removeAll()
            try? FileManager.default.removeItem(at: fileURL)
        }
    }

    // MARK: - 磁盘读写（仅在 queue 上调用）

    private func loadFromDisk() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([String: AssetSizeEntry].self, from: data) {
            entries = decoded
        }
    }

    private func scheduleSaveLocked() {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.writeToDiskLocked()
        }
        pendingSave = work
        queue.asyncAfter(deadline: .now() + 1.0, execute: work)
    }

    private func writeToDiskLocked() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(entries) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
