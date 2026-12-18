import SwiftUI

/// 全局配色与样式常量：深灰渐变底 + 克制科技感强调色
enum AppTheme {

    // MARK: - 背景

    static let backgroundTop = Color(red: 0.078, green: 0.086, blue: 0.106)
    static let backgroundMid = Color(red: 0.055, green: 0.062, blue: 0.078)
    static let backgroundBottom = Color(red: 0.031, green: 0.035, blue: 0.043)

    static var background: LinearGradient {
        LinearGradient(
            colors: [backgroundTop, backgroundMid, backgroundBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // MARK: - 卡片

    static let cardFill = Color.white.opacity(0.055)
    static let cardStroke = Color.white.opacity(0.075)
    static let cellPlaceholder = Color.white.opacity(0.05)
    static let cardCornerRadius: CGFloat = 16

    // MARK: - 强调色（冷青 → 靛蓝）

    static let accentStart = Color(red: 0.373, green: 0.788, blue: 0.961)
    static let accentEnd = Color(red: 0.451, green: 0.541, blue: 0.976)

    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [accentStart, accentEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // MARK: - 危险色（删除）

    static let dangerStart = Color(red: 0.969, green: 0.463, blue: 0.435)
    static let dangerEnd = Color(red: 0.906, green: 0.267, blue: 0.365)

    static var dangerGradient: LinearGradient {
        LinearGradient(
            colors: [dangerStart, dangerEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // MARK: - 文字

    static let textPrimary = Color.white.opacity(0.94)
    static let textSecondary = Color.white.opacity(0.52)
    static let textTertiary = Color.white.opacity(0.34)
}
