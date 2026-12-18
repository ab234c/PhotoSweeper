import Foundation
import Photos

/// 相册中单个媒体资源（照片 / 视频）的轻量模型。
/// 保留 `PHAsset` 引用以便按需请求缩略图与执行删除。
struct MediaItem: Identifiable, Equatable {

    let id: String
    let asset: PHAsset

    let creationDate: Date
    let mediaType: PHAssetMediaType
    let isScreenshot: Bool
    let isLivePhoto: Bool
    let duration: TimeInterval
    let pixelWidth: Int
    let pixelHeight: Int

    /// 字节数（来自缓存或本次扫描结果）
    var byteSize: Int64
    /// 是否为估算值（KVC 取不到 fileSize 时的降级结果）
    var isSizeEstimated: Bool

    init(asset: PHAsset, byteSize: Int64, isSizeEstimated: Bool) {
        self.id = asset.localIdentifier
        self.asset = asset
        self.creationDate = asset.creationDate ?? asset.modificationDate ?? Date(timeIntervalSince1970: 0)
        self.mediaType = asset.mediaType
        self.isScreenshot = asset.mediaSubtypes.contains(.photoScreenshot)
        self.isLivePhoto = asset.mediaSubtypes.contains(.photoLive)
        self.duration = asset.duration
        self.pixelWidth = asset.pixelWidth
        self.pixelHeight = asset.pixelHeight
        self.byteSize = byteSize
        self.isSizeEstimated = isSizeEstimated
    }

    var isVideo: Bool { mediaType == .video }

    var durationText: String { ByteFormatter.durationText(duration) }

    var sizeText: String {
        ByteFormatter.string(from: byteSize, estimated: isSizeEstimated)
    }

    /// 用宽/高比估算网格单元高度（瀑布流用）
    var aspectRatio: CGFloat {
        guard pixelWidth > 0, pixelHeight > 0 else { return 1 }
        return CGFloat(pixelHeight) / CGFloat(pixelWidth)
    }

    static func == (lhs: MediaItem, rhs: MediaItem) -> Bool {
        lhs.id == rhs.id
            && lhs.byteSize == rhs.byteSize
            && lhs.isSizeEstimated == rhs.isSizeEstimated
    }
}
