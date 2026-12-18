import Foundation

/// 排序模式：拍摄时间升/降序、文件大小升/降序
enum SortOption: String, CaseIterable, Identifiable {
    case dateDescending
    case dateAscending
    case sizeDescending
    case sizeAscending

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dateDescending: return "时间：最新优先"
        case .dateAscending:  return "时间：最早优先"
        case .sizeDescending: return "大小：从大到小"
        case .sizeAscending:  return "大小：从小到大"
        }
    }

    var shortTitle: String {
        switch self {
        case .dateDescending: return "最新"
        case .dateAscending:  return "最早"
        case .sizeDescending: return "体积↓"
        case .sizeAscending:  return "体积↑"
        }
    }

    var symbol: String {
        switch self {
        case .dateDescending: return "calendar.badge.clock"
        case .dateAscending:  return "calendar"
        case .sizeDescending: return "arrow.down.circle"
        case .sizeAscending:  return "arrow.up.circle"
        }
    }

    /// 稳定排序比较器：大小相同时用时间兜底，避免顺序抖动
    func areInIncreasingOrder(_ lhs: MediaItem, _ rhs: MediaItem) -> Bool {
        switch self {
        case .dateDescending:
            if lhs.creationDate == rhs.creationDate { return lhs.id < rhs.id }
            return lhs.creationDate > rhs.creationDate
        case .dateAscending:
            if lhs.creationDate == rhs.creationDate { return lhs.id < rhs.id }
            return lhs.creationDate < rhs.creationDate
        case .sizeDescending:
            if lhs.byteSize == rhs.byteSize { return lhs.creationDate > rhs.creationDate }
            return lhs.byteSize > rhs.byteSize
        case .sizeAscending:
            if lhs.byteSize == rhs.byteSize { return lhs.creationDate > rhs.creationDate }
            return lhs.byteSize < rhs.byteSize
        }
    }
}
