import SwiftUI

/// 启动占位：权限弹窗展示期间
struct LaunchPlaceholderView: View {
    var body: some View {
        VStack(spacing: 18) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(AppTheme.accentStart)
                .scaleEffect(1.1)

            Text("正在准备相册访问权限…")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}

/// 权限引导页：用户拒绝或受限后展示
struct PermissionGuideView: View {

    let onOpenSettings: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)

            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(AppTheme.accentGradient)
                .padding(.bottom, 26)

            Text("需要相册访问权限")
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.textPrimary)

            Text("PhotoSweeper 只在本机读取相册元数据，\n不会上传任何照片或视频。")
                .font(.system(size: 13.5))
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(5)
                .padding(.top, 10)
                .padding(.horizontal, 40)

            VStack(alignment: .leading, spacing: 12) {
                hintRow(index: "1", text: "点击下方「前往设置」")
                hintRow(index: "2", text: "进入「照片」权限项")
                hintRow(index: "3", text: "选择「完整访问权限」")
            }
            .padding(.vertical, 22)
            .padding(.horizontal, 22)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                    .fill(AppTheme.cardFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.cardStroke, lineWidth: 1)
            )
            .padding(.top, 30)
            .padding(.horizontal, 28)

            Button(action: onOpenSettings) {
                Text("前往设置")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.86))
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                            .fill(AppTheme.accentGradient)
                    )
            }
            .buttonStyle(.plain)
            .padding(.top, 26)
            .padding(.horizontal, 28)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func hintRow(index: String, text: String) -> some View {
        HStack(spacing: 10) {
            Text(index)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Color.black.opacity(0.8))
                .frame(width: 18, height: 18)
                .background(Circle().fill(AppTheme.accentStart))
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.textSecondary)
            Spacer(minLength: 0)
        }
    }
}

/// 空状态
struct EmptyGalleryView: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(AppTheme.textTertiary)
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(AppTheme.textSecondary)
            Text(subtitle)
                .font(.system(size: 12.5))
                .foregroundStyle(AppTheme.textTertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 120)
        .padding(.horizontal, 40)
    }
}
