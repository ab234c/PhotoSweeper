import SwiftUI
import UIKit
import Photos
import AVKit

/// 全屏预览：长按网格单元后弹出，可看大图 / 播放视频，再决定是否勾选或删除
struct MediaPreviewView: View {

    let item: MediaItem
    @ObservedObject var viewModel: LibraryViewModel

    @Environment(\.dismiss) private var dismiss

    @State private var image: UIImage?
    @State private var player: AVPlayer?
    @State private var loadFailed = false
    @State private var isLoading = true
    @State private var showDeleteConfirm = false

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日 HH:mm"
        return formatter
    }()

    private var isSelected: Bool { viewModel.isSelected(item) }

    var body: some View {
        ZStack {
            Color.black.opacity(0.97).ignoresSafeArea()

            content

            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 0)
                bottomBar
            }
        }
        .statusBarHidden(false)
        .task(id: item.id) { await loadMedia() }
        .onDisappear { player?.pause() }
        .alert("删除这个项目？", isPresented: $showDeleteConfirm) {
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) {
                Task {
                    await viewModel.delete(items: [item])
                    dismiss()
                }
            }
        } message: {
            Text("\(item.isVideo ? "视频" : "照片") · \(item.sizeText)\n删除后会先进入系统「最近删除」，30 天内可恢复。")
        }
    }

    // MARK: - 主体内容

    @ViewBuilder
    private var content: some View {
        if item.isVideo {
            if let player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
                    .onAppear { player.play() }
            } else {
                loadingView
            }
        } else if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.vertical, 40)
                .overlay(alignment: .topTrailing) {
                    if item.isLivePhoto { liveBadge.padding(.trailing, 16) }
                }
        } else if loadFailed {
            VStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 26, weight: .light))
                Text("这张图片暂时无法加载（可能在 iCloud 未下载）")
                    .font(.system(size: 13))
            }
            .foregroundStyle(AppTheme.textSecondary)
        } else {
            loadingView
        }
    }

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(AppTheme.accentStart)
            Text(item.isVideo ? "正在准备视频…" : "正在加载大图…")
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private var liveBadge: some View {
        HStack(spacing: 3) {
            Image(systemName: "livephoto")
                .font(.system(size: 9, weight: .semibold))
            Text("实况")
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(Color.white.opacity(0.9))
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(Capsule().fill(Color.black.opacity(0.5)))
    }

    // MARK: - 顶栏

    private var topBar: some View {
        HStack(alignment: .center, spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color.white.opacity(0.10)))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(Self.dateFormatter.string(from: item.creationDate))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(subtitleText)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(
            LinearGradient(
                colors: [Color.black.opacity(0.55), Color.clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        )
    }

    private var subtitleText: String {
        var parts: [String] = [item.isVideo ? "视频" : "照片"]
        if item.isScreenshot { parts.append("截图") }
        if item.isLivePhoto { parts.append("实况") }
        parts.append(item.sizeText)
        if item.pixelWidth > 0 { parts.append("\(item.pixelWidth)×\(item.pixelHeight)") }
        return parts.joined(separator: " · ")
    }

    // MARK: - 底栏

    private var bottomBar: some View {
        VStack(spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                    viewModel.toggleSelection(item)
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 14, weight: .semibold))
                    Text(isSelected ? "已选中，点此取消" : "加入待删除")
                        .font(.system(size: 14.5, weight: .semibold))
                }
                .foregroundStyle(isSelected ? Color.black.opacity(0.85) : AppTheme.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            isSelected
                                ? AnyShapeStyle(AppTheme.accentGradient)
                                : AnyShapeStyle(Color.white.opacity(0.10))
                        )
                )
            }
            .buttonStyle(.plain)

            Button {
                showDeleteConfirm = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "trash")
                        .font(.system(size: 12.5, weight: .bold))
                    Text("直接删除这个")
                        .font(.system(size: 14.5, weight: .semibold))
                }
                .foregroundStyle(Color.black.opacity(0.85))
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.dangerGradient)
                )
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isDeleting)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 6)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    LinearGradient(
                        colors: [Color.clear, Color.white.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: - 媒体加载

    private func loadMedia() async {
        if item.isVideo {
            await loadVideo()
        } else {
            await loadFullImage()
        }
    }

    private func loadFullImage() async {
        let scale = UIScreen.main.scale
        let bounds = UIScreen.main.bounds
        let target = CGSize(width: bounds.width * scale, height: bounds.height * scale)

        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .exact
        options.version = .current

        let result: UIImage? = await withCheckedContinuation { continuation in
            var resumed = false
            PHImageManager.default().requestImage(
                for: item.asset,
                targetSize: target,
                contentMode: .aspectFit,
                options: options
            ) { image, info in
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if isDegraded { return }
                if resumed { return }
                resumed = true

                if info?[PHImageErrorKey] != nil, image == nil {
                    continuation.resume(returning: nil)
                } else if info?[PHImageCancelledKey] != nil {
                    continuation.resume(returning: nil)
                } else {
                    continuation.resume(returning: image)
                }
            }
        }

        await MainActor.run {
            isLoading = false
            if let result {
                image = result
            } else {
                loadFailed = true
            }
        }
    }

    private func loadVideo() async {
        let options = PHVideoRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .automatic

        let avAsset: AVAsset? = await withCheckedContinuation { continuation in
            PHImageManager.default().requestAVAsset(forVideo: item.asset, options: options) { asset, _, _ in
                continuation.resume(returning: asset)
            }
        }

        await MainActor.run {
            isLoading = false
            guard let avAsset else {
                loadFailed = true
                return
            }
            let newPlayer = AVPlayer(playerItem: AVPlayerItem(asset: avAsset))
            player = newPlayer
            newPlayer.play()
        }
    }
}
