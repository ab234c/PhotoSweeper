import Foundation

/// 筛选模式：全部 / 仅照片 / 仅视频 / 仅截图 / 仅实况照片
enum FilterOption: String, CaseIterable, Identifiable {
    case all
    case photo
    case video
    case screenshot
    case livePhoto

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:        return "全部"
        case .photo:      return "照片"
        case .video:      return "视频"
        case .screenshot: return "截图"
        case .livePhoto:  return "实况"
        }
    }

    var symbol: String {
        switch self {
        case .all:        return "square.grid.2x2"
        case .photo:      return "photo"
        case .video:      return "video"
        case .screenshot: return "crop"
        case .livePhoto:  return "livephoto"
        }
    }

    func matches(_ item: MediaItem) -> Bool {
        switch self {
        case .all:        return true
        case .photo:      return !item.isVideo
        case .video:      return item.isVideo
        case .screenshot: return item.isScreenshot
        case .livePhoto:  return item.isLivePhoto
        }
    }
}
