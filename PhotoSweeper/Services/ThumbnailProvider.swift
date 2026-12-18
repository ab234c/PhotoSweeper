import Foundation
import Photos
import UIKit

/// 缩略图请求与预取。
/// 使用 `PHCachingImageManager.requestImage` 配合 targetSize 与 `.opportunistic` 投递模式；
/// 滚动前的预取通过 `startCachingImages` 完成。
final class ThumbnailProvider: @unchecked Sendable {

    static let shared = ThumbnailProvider()

    private let manager = PHCachingImageManager()
    private let lock = NSLock()
    private var cachedAssets: [PHAsset] = []
    private var cachedTargetSize: CGSize = .zero

    private init() {}

    // MARK: - 请求选项

    private func makeOptions(opportunistic: Bool) -> PHImageRequestOptions {
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.resizeMode = .fast
        options.deliveryMode = opportunistic ? .opportunistic : .highQualityFormat
        return options
    }

    // MARK: - 单张缩略图

    /// 异步获取缩略图。只回调一次，忽略 degraded 中间结果。
    func thumbnail(for asset: PHAsset, targetSize: CGSize) async -> UIImage? {
        await withCheckedContinuation { (continuation: CheckedContinuation<UIImage?, Never>) in
            let box = ContinuationBox()
            let options = makeOptions(opportunistic: false)
            manager.requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: .aspectFill,
                options: options
            ) { image, info in
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if isDegraded { return }
                if box.claim() {
                    continuation.resume(returning: image)
                }
            }
        }
    }

    // MARK: - 预取

    func startCaching(_ assets: [PHAsset], targetSize: CGSize) {
        guard !assets.isEmpty, targetSize.width > 0, targetSize.height > 0 else { return }

        lock.lock()
        let previous = cachedAssets
        let previousSize = cachedTargetSize
        cachedAssets = assets
        cachedTargetSize = targetSize
        lock.unlock()

        if !previous.isEmpty, previousSize.width > 0 {
            manager.stopCachingImages(
                for: previous,
                targetSize: previousSize,
                contentMode: .aspectFill,
                options: makeOptions(opportunistic: true)
            )
        }

        manager.startCachingImages(
            for: assets,
            targetSize: targetSize,
            contentMode: .aspectFill,
            options: makeOptions(opportunistic: true)
        )
    }

    func stopCachingAll() {
        lock.lock()
        cachedAssets = []
        cachedTargetSize = .zero
        lock.unlock()
        manager.stopCachingImagesForAllAssets()
    }
}

/// 保证 CheckedContinuation 只被 resume 一次
private final class ContinuationBox {
    private var finished = false
    private let lock = NSLock()

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if finished { return false }
        finished = true
        return true
    }
}
