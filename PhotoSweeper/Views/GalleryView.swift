import SwiftUI
import UIKit
import Photos

/// 主网格页：三列瀑布流 + 扫描进度 + 批量操作
struct GalleryView: View {

    @ObservedObject var viewModel: LibraryViewModel

    @State private var showDeleteConfirm = false
    @State private var previewItem: MediaItem?

    private let columnCount = 3
    private let spacing: CGFloat = 6
    private let horizontalPadding: CGFloat = 12

    private var columnWidth: CGFloat {
        let screenWidth = UIScreen.main.bounds.width
        let usable = screenWidth - horizontalPadding * 2 - spacing * CGFloat(columnCount - 1)
        return max(usable / CGFloat(columnCount), 56)
    }

    var body: some View {
        VStack(spacing: 0) {
            TopBarView(viewModel: viewModel)
            scanBanner
            hintRow

            grid

            BottomActionBar(viewModel: viewModel) {
                showDeleteConfirm = true
            }
        }
        .alert("删除所选项目？", isPresented: $showDeleteConfirm) {
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) {
                Task { await viewModel.deleteSelected() }
            }
        } message: {
            Text("将从相册移除 \(viewModel.selectedIDs.count) 项，合计 \(ByteFormatter.string(from: viewModel.selectedByteSize, estimated: viewModel.selectedHasEstimate))。删除的项目会先进入系统「最近删除」。")
        }
        .task(id: viewModel.displayedItems.count) {
            prefetchThumbnails()
        }
        .fullScreenCover(item: $previewItem) { item in
            MediaPreviewView(item: item, viewModel: viewModel)
        }
        .onDisappear {
            ThumbnailProvider.shared.stopCachingAll()
        }
    }

    // MARK: - 扫描进度

    @ViewBuilder
    private var scanBanner: some View {
        if viewModel.isScanning {
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    Text(viewModel.scanText)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(AppTheme.textSecondary)
                        .contentTransition(.numericText())

                    Spacer(minLength: 0)

                    if viewModel.scanProgress > 0 {
                        Text("\(Int(viewModel.scanProgress * 100))%")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(AppTheme.accentStart)
                    }
                }

                ProgressView(value: viewModel.scanProgress)
                    .progressViewStyle(.linear)
                    .tint(AppTheme.accentStart)
                    .scaleEffect(x: 1, y: 0.7, anchor: .center)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .transition(.opacity)
        }
    }

    // MARK: - 操作提示

    @ViewBuilder
    private var hintRow: some View {
        if !viewModel.displayedItems.isEmpty {
            HStack(spacing: 5) {
                Image(systemName: "hand.tap")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("长按可预览 · 轻点选中")
                    .font(.system(size: 10.5))
            }
            .foregroundStyle(AppTheme.textTertiary)
            .padding(.bottom, 6)
        }
    }

    // MARK: - 网格
    private var grid: some View {
        ScrollView(.vertical, showsIndicators: false) {
            if viewModel.displayedItems.isEmpty {
                if viewModel.isScanning {
                    loadingPlaceholder
                } else {
                    EmptyGalleryView(
                        title: "这里还没有内容",
                        subtitle: "当前筛选条件下没有照片或视频，换个筛选试试。"
                    )
                }
            } else {
                masonryGrid
            }
        }
        .scrollIndicators(.hidden)
    }

    private var masonryGrid: some View {
        HStack(alignment: .top, spacing: spacing) {
            ForEach(0..<columnCount, id: \.self) { column in
                LazyVStack(spacing: spacing) {
                    ForEach(columnItems[column]) { item in
                        AssetCell(
                            item: item,
                            width: columnWidth,
                            height: cellHeight(for: item),
                            isSelected: viewModel.isSelected(item),
                            onTap: {
                                withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
                                    viewModel.toggleSelection(item)
                                }
                            },
                            onLongPress: {
                                UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                                previewItem = item
                            }
                        )
                    }
                }
                .frame(width: columnWidth, alignment: .top)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, horizontalPadding)
        .padding(.top, 2)
        .padding(.bottom, 20)
    }

    private var loadingPlaceholder: some View {
        VStack(spacing: 14) {
            ProgressView()
                .progressViewStyle(.circular)
                .tint(AppTheme.accentStart)
            Text("正在扫描相册，请稍候…")
                .font(.system(size: 13))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 140)
    }

    // MARK: - 瀑布流分列

    /// 按当前列高度做贪心分配，形成高低错落的瀑布流
    private var columnItems: [[MediaItem]] {
        var buckets: [[MediaItem]] = Array(repeating: [], count: columnCount)
        var heights: [CGFloat] = Array(repeating: 0, count: columnCount)

        for item in viewModel.displayedItems {
            var target = 0
            var minHeight = CGFloat.greatestFiniteMagnitude
            for index in 0..<columnCount where heights[index] < minHeight {
                minHeight = heights[index]
                target = index
            }
            buckets[target].append(item)
            heights[target] += cellHeight(for: item) + spacing
        }
        return buckets
    }

    private func cellHeight(for item: MediaItem) -> CGFloat {
        let ratio = item.aspectRatio
        let raw = columnWidth * ratio
        return min(max(raw, columnWidth * 0.75), columnWidth * 1.55)
    }

    // MARK: - 预取

    private func prefetchThumbnails() {
        let scale = UIScreen.main.scale
        let target = CGSize(width: columnWidth * scale, height: columnWidth * scale)
        let assets = viewModel.displayedItems.prefix(150).map(\.asset)
        ThumbnailProvider.shared.startCaching(Array(assets), targetSize: target)
    }
}
