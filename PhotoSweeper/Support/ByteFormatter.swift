import Foundation

/// 字节数格式化：自动选择 KB / MB / GB 单位
enum ByteFormatter {

    static func string(from bytes: Int64) -> String {
        guard bytes > 0 else { return "0 B" }

        let units = ["B", "KB", "MB", "GB", "TB"]
        var value = Double(bytes)
        var index = 0

        while value >= 1024 && index < units.count - 1 {
            value /= 1024
            index += 1
        }

        if index == 0 {
            return "\(bytes) B"
        }

        let digits: Int
        if value >= 100 {
            digits = 0
        } else if value >= 10 {
            digits = 1
        } else {
            digits = 2
        }
        return String(format: "%.\(digits)f", value) + " " + units[index]
    }

    /// 带估算前缀的展示
    static func string(from bytes: Int64, estimated: Bool) -> String {
        let text = string(from: bytes)
        return estimated ? "≈ " + text : text
    }

    static func durationText(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds > 0 else { return "" }
        let total = Int(seconds.rounded())
        let hour = total / 3600
        let minute = (total % 3600) / 60
        let second = total % 60
        if hour > 0 {
            return String(format: "%d:%02d:%02d", hour, minute, second)
        }
        return String(format: "%02d:%02d", minute, second)
    }
}
