import SwiftUI
import UIKit
import Photos

/// 网格单元：缩略图 + 类型角标 + 选中态
struct AssetCell: View {

    let item: MediaItem
    let width: CGFloat
    let height: CGFloat
    let isSelected: Bool
    let onTap: () -> Void
    let onLongPress: () -> Void

    @State private var image: UIImage?
    @State private var loadFailed = false

    var body: some View {
        cellContent
            .contentShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
            .onTapGesture { onTap() }
            .onLongPressGesture(minimumDuration: 0.32) { onLongPress() }
            .task(id: item.id) {
                await loadThumbnail()
            }
    }

    private var cellContent: some View {
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                    .fill(AppTheme.cellPlaceholder)

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else if loadFailed {
                    Image(systemName: "photo")
                        .font(.system(size: 18, weight: .light))
                        .foregroundStyle(AppTheme.textTertiary)
                } else {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(Color.white.opacity(0.28))
                        .scaleEffect(0.7)
                }
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
            .overlay(alignment: .topLeading) { typeBadges }
            .overlay(alignment: .bottom) { bottomInfo }
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                    .fill(Color.black.opacity(isSelected ? 0.30 : 0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.accentGradient, lineWidth: 2)
                    .opacity(isSelected ? 1 : 0)
            )
            .overlay(alignment: .topTrailing) { selectionCheck }
            .scaleEffect(isSelected ? 0.94 : 1.0)
            .shadow(color: Color.black.opacity(isSelected ? 0.35 : 0), radius: 10, x: 0, y: 4)
            .animation(.spring(response: 0.32, dampingFraction: 0.72), value: isSelected)
        }
    }

    // MARK: - 缩略图

    private func loadThumbnail() async {
        guard image == nil else { return }
        let scale = UIScreen.main.scale
        let target = CGSize(width: max(width, 1) * scale, height: max(height, 1) * scale)
        let result = await ThumbnailProvider.shared.thumbnail(for: item.asset, targetSize: target)
        await MainActor.run {
            if let result {
                image = result
            } else {
                loadFailed = true
            }
        }
    }

    // MARK: - 角标

    @ViewBuilder
    private var typeBadges: some View {
        HStack(spacing: 4) {
            if item.isLivePhoto {
                badge(text: "实况", icon: "livephoto")
            }
            if item.isScreenshot {
                badge(text: "截图", icon: "crop")
            }
        }
        .padding(5)
    }

    @ViewBuilder
    private var bottomInfo: some View {
        HStack(spacing: 4) {
            if item.isVideo, !item.durationText.isEmpty {
                HStack(spacing: 3) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 7, weight: .bold))
                    Text(item.durationText)
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(Color.white.opacity(0.92))
                .padding(.horizontal, 5)
                .padding(.vertical, 2.5)
                .background(
                    Capsule().fill(Color.black.opacity(0.45))
                )
            }

            Spacer(minLength: 0)

            if item.byteSize > 0 {
                Text(item.sizeText)
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.82))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2.5)
                    .background(
                        Capsule().fill(Color.black.opacity(0.45))
                    )
            }
        }
        .padding(5)
    }

    private func badge(text: String, icon: String) -> some View {
        HStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 7.5, weight: .semibold))
            Text(text)
                .font(.system(size: 9, weight: .semibold))
        }
        .foregroundStyle(Color.white.opacity(0.9))
        .padding(.horizontal, 5)
        .padding(.vertical, 2.5)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.42))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 0.6))
        )
    }

    @ViewBuilder
    private var selectionCheck: some View {
        ZStack {
            Circle()
                .fill(isSelected ? AnyShapeStyle(AppTheme.accentGradient) : AnyShapeStyle(Color.black.opacity(0.30)))
                .frame(width: 20, height: 20)
                .overlay(
                    Circle().strokeBorder(Color.white.opacity(isSelected ? 0.0 : 0.55), lineWidth: 1.2)
                )

            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundStyle(Color.black.opacity(0.82))
            }
        }
        .padding(6)
        .scaleEffect(isSelected ? 1 : 0.85)
        .opacity(isSelected ? 1 : 0.75)
        .animation(.spring(response: 0.28, dampingFraction: 0.7), value: isSelected)
    }
}
