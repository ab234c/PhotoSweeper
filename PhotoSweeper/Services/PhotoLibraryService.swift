import Foundation
import Photos
import UIKit

/// 相册访问与资源枚举服务
final class PhotoLibraryService: @unchecked Sendable {

    static let shared = PhotoLibraryService()

    private init() {}

    // MARK: - 权限

    var authorizationStatus: PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    /// 请求完整读写权限
    func requestAuthorization() async -> PHAuthorizationStatus {
        await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }

    var isAuthorized: Bool {
        let status = authorizationStatus
        return status == .authorized || status == .limited
    }

    // MARK: - 资源枚举

    /// 拉取相册全部照片与视频（不含隐藏资源）
    func fetchAllAssets() -> [PHAsset] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.includeHiddenAssets = false

        let result = PHAsset.fetchAssets(with: options)
        var assets: [PHAsset] = []
        assets.reserveCapacity(result.count)
        result.enumerateObjects { asset, _, _ in
            assets.append(asset)
        }
        return assets
    }

    // MARK: - 有限访问

    /// 弹出系统「选择更多照片」面板（有限授权模式下使用）
    /// 说明：`presentLimitedLibraryPicker(from:)` 在不同 SDK 版本中符号不稳定，
    /// 这里用 ObjC 运行时按 selector 调用，取不到时兜底跳系统设置页。
    @MainActor
    func presentLimitedLibraryPicker() {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
            let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first,
            let root = window.rootViewController else {
            openSystemSettings()
            return
        }

        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }

        let selector = NSSelectorFromString("presentLimitedLibraryPickerFromViewController:")
        let library = PHPhotoLibrary.shared()
        if library.responds(to: selector) {
            _ = library.perform(selector, with: top)
        } else {
            openSystemSettings()
        }
    }

    /// 跳转本 App 的系统设置页
    @MainActor
    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

// MARK: - 单个资源的字节数解析

/// 单张资源的体积解析。
/// 主路径：`PHAssetResource.assetResources(for:)` 取第一个 resource，通过 KVC 读取私有键 `fileSize`；
/// 该键为 nil 或 0 时，降级为像素估算并标记 `isEstimated = true`。
enum AssetSizeResolver {

    /// 估算系数：约 0.375 字节/像素（HEIC/JPEG 混合场景的经验值）
    private static let estimatedBytesPerPixel: Int64 = 3
    private static let estimateDivisor: Int64 = 8

    static func resolve(_ asset: PHAsset) -> AssetSizeEntry {
        let resources = PHAssetResource.assetResources(for: asset)

        // 主资源优先；同时把附加资源（如实况照片的配对视频）计入总量
        var total: Int64 = 0
        var foundAny = false

        for resource in resources {
            if let number = resource.value(forKey: "fileSize") as? NSNumber {
                let value = number.int64Value
                if value > 0 {
                    total += value
                    foundAny = true
                }
            }
        }

        if foundAny, total > 0 {
            return AssetSizeEntry(byteSize: total, isEstimated: false, updatedAt: Date())
        }

        // 降级：像素估算
        let pixels = Int64(max(asset.pixelWidth, 0)) * Int64(max(asset.pixelHeight, 0))
        let estimate = pixels > 0 ? max(pixels * estimatedBytesPerPixel / estimateDivisor, 1) : 0
        return AssetSizeEntry(byteSize: estimate, isEstimated: true, updatedAt: Date())
    }
}
