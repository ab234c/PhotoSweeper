import Foundation
import UIKit
import Photos
import SwiftUI

/// 扫描阶段
enum ScanPhase: Equatable {
    case idle
    case fetching
    case scanning(processed: Int, total: Int)
    case ready
}

@MainActor
final class LibraryViewModel: ObservableObject {

    // MARK: - 状态

    @Published private(set) var authorizationStatus: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    @Published private(set) var allItems: [MediaItem] = []
    @Published private(set) var displayedItems: [MediaItem] = []
    @Published private(set) var selectedIDs: Set<String> = []
    @Published private(set) var scanPhase: ScanPhase = .idle
    @Published private(set) var cacheCount: Int = 0
    @Published private(set) var isDeleting: Bool = false

    @Published var sortOption: SortOption = .dateDescending {
        didSet { recomputeDisplayed() }
    }

    @Published var filterOption: FilterOption = .all {
        didSet {
            recomputeDisplayed()
            pruneSelection()
        }
    }

    @Published var alertMessage: String?
    @Published var showSettings: Bool = false

    private var indexByID: [String: Int] = [:]
    private var isLoading = false

    // MARK: - 派生值

    var isScanning: Bool {
        switch scanPhase {
        case .fetching, .scanning: return true
        case .idle, .ready: return false
        }
    }

    var scanProgress: Double {
        if case let .scanning(processed, total) = scanPhase, total > 0 {
            return Double(processed) / Double(total)
        }
        return 0
    }

    var scanText: String {
        switch scanPhase {
        case .idle:
            return ""
        case .fetching:
            return "正在读取相册资源…"
        case let .scanning(processed, total):
            return "正在统计文件大小 \(processed)/\(total)"
        case .ready:
            return "已就绪"
        }
    }

    var selectedItems: [MediaItem] {
        allItems.filter { selectedIDs.contains($0.id) }
    }

    var selectedByteSize: Int64 {
        allItems.reduce(into: Int64(0)) { partial, item in
            if selectedIDs.contains(item.id) { partial += item.byteSize }
        }
    }

    var selectedHasEstimate: Bool {
        allItems.contains { selectedIDs.contains($0.id) && $0.isSizeEstimated }
    }

    var displayedByteSize: Int64 {
        displayedItems.reduce(into: Int64(0)) { $0 += $1.byteSize }
    }

    var allSelected: Bool {
        !displayedItems.isEmpty && selectedIDs.count >= displayedItems.count
    }

    var isLimitedAccess: Bool { authorizationStatus == .limited }

    // MARK: - 生命周期

    func prepare() async {
        authorizationStatus = PhotoLibraryService.shared.authorizationStatus

        if authorizationStatus == .notDetermined {
            authorizationStatus = await PhotoLibraryService.shared.requestAuthorization()
        }

        if authorizationStatus == .authorized || authorizationStatus == .limited {
            await loadLibrary()
        }
    }

    func refreshAuthorizationStatus() {
        let status = PhotoLibraryService.shared.authorizationStatus
        guard status != authorizationStatus else { return }
        authorizationStatus = status
        if status == .authorized || status == .limited {
            Task { await loadLibrary() }
        }
    }

    // MARK: - 加载 / 扫描

    func loadLibrary() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        scanPhase = .fetching
        selectedIDs = []
        cacheCount = SizeCacheStore.shared.count

        let assets = await Task.detached(priority: .userInitiated) {
            PhotoLibraryService.shared.fetchAllAssets()
        }.value

        let cached = await Task.detached(priority: .userInitiated) {
            SizeCacheStore.shared.snapshot()
        }.value

        var items: [MediaItem] = []
        items.reserveCapacity(assets.count)
        var missing: [PHAsset] = []
        var indexMap: [String: Int] = [:]
        indexMap.reserveCapacity(assets.count)

        for asset in assets {
            let identifier = asset.localIdentifier
            let entry = cached[identifier]
            items.append(MediaItem(
                asset: asset,
                byteSize: entry?.byteSize ?? 0,
                isSizeEstimated: entry?.isEstimated ?? true
            ))
            indexMap[identifier] = items.count - 1
            if entry == nil { missing.append(asset) }
        }

        allItems = items
        indexByID = indexMap
        recomputeDisplayed()

        if missing.isEmpty {
            scanPhase = .ready
            cacheCount = SizeCacheStore.shared.count
            return
        }

        // 增量扫描：只对缓存缺失的资源读取体积，分批刷新 UI 进度
        let total = missing.count
        let batchSize = 60
        scanPhase = .scanning(processed: 0, total: total)

        var collected: [String: AssetSizeEntry] = [:]
        var cursor = 0

        while cursor < total {
            let end = min(cursor + batchSize, total)
            let batch = Array(missing[cursor..<end])

            let resolved = await Task.detached(priority: .utility) { () -> [String: AssetSizeEntry] in
                var map: [String: AssetSizeEntry] = [:]
                map.reserveCapacity(batch.count)
                for asset in batch {
                    map[asset.localIdentifier] = AssetSizeResolver.resolve(asset)
                }
                return map
            }.value

            collected.merge(resolved) { _, new in new }
            applyResolvedSizes(resolved)
            cursor = end
            scanPhase = .scanning(processed: cursor, total: total)
            recomputeDisplayed()
            await Task.yield()
        }

        SizeCacheStore.shared.upsert(collected)
        SizeCacheStore.shared.flush()
        cacheCount = SizeCacheStore.shared.count
        scanPhase = .ready
        recomputeDisplayed()
    }

    func rescan() async {
        guard !isScanning else { return }
        await loadLibrary()
    }

    /// 清空本地体积缓存并重新全量扫描
    func clearSizeCacheAndRescan() async {
        guard !isScanning else { return }
        SizeCacheStore.shared.clear()
        cacheCount = 0
        await loadLibrary()
    }

    // MARK: - 排序 / 筛选

    private func recomputeDisplayed() {
        let filtered = allItems.filter { filterOption.matches($0) }
        displayedItems = filtered.sorted { sortOption.areInIncreasingOrder($0, $1) }
    }

    private func applyResolvedSizes(_ map: [String: AssetSizeEntry]) {
        for (identifier, entry) in map {
            guard let index = indexByID[identifier], index < allItems.count else { continue }
            allItems[index].byteSize = entry.byteSize
            allItems[index].isSizeEstimated = entry.isEstimated
        }
    }

    // MARK: - 选择

    func toggleSelection(_ item: MediaItem) {
        if selectedIDs.contains(item.id) {
            selectedIDs.remove(item.id)
        } else {
            selectedIDs.insert(item.id)
        }
    }

    func isSelected(_ item: MediaItem) -> Bool {
        selectedIDs.contains(item.id)
    }

    func selectAllDisplayed() {
        selectedIDs.formUnion(displayedItems.map(\.id))
    }

    func clearSelection() {
        withAnimation(.easeInOut(duration: 0.2)) {
            selectedIDs.removeAll()
        }
    }

    private func pruneSelection() {
        let allowed = Set(displayedItems.map(\.id))
        let pruned = selectedIDs.intersection(allowed)
        if pruned != selectedIDs {
            selectedIDs = pruned
        }
    }

    // MARK: - 删除

    func deleteSelected() async {
        let items = allItems.filter { selectedIDs.contains($0.id) }
        await delete(items: items)
    }

    /// 删除指定项目（网格批量删除与预览页单项删除共用）
    func delete(items: [MediaItem]) async {
        guard !items.isEmpty, !isDeleting else { return }

        let identifiers = Set(items.map(\.id))
        let assets = items.map(\.asset)

        isDeleting = true
        defer { isDeleting = false }

        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.deleteAssets(assets as NSArray)
            }

            withAnimation(.easeInOut(duration: 0.28)) {
                allItems.removeAll { identifiers.contains($0.id) }
                selectedIDs.subtract(identifiers)
            }

            var newIndexMap: [String: Int] = [:]
            newIndexMap.reserveCapacity(allItems.count)
            for (index, item) in allItems.enumerated() {
                newIndexMap[item.id] = index
            }
            indexByID = newIndexMap

            recomputeDisplayed()
            SizeCacheStore.shared.remove(identifiers: Array(identifiers))
            cacheCount = SizeCacheStore.shared.count

            alertMessage = "已删除 \(assets.count) 项，项目会先进入系统「最近删除」。"
        } catch {
            let nsError = error as NSError
            // 3072 == PHPhotosError.userCancelled；同时兼容系统级取消
            let cancelled = nsError.code == NSUserCancelledError
                || (nsError.domain == PHPhotosErrorDomain && nsError.code == 3072)
            if cancelled {
                alertMessage = "已取消删除，相册未做任何改动。"
            } else {
                alertMessage = "删除失败：\(error.localizedDescription)"
            }
        }
    }

    // MARK: - 其他

    func presentLimitedPicker() {
        PhotoLibraryService.shared.presentLimitedLibraryPicker()
    }

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
