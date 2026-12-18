import SwiftUI

/// 底部毛玻璃操作栏：已选数量 / 总大小 / 全选 / 清空 / 删除
struct BottomActionBar: View {

    @ObservedObject var viewModel: LibraryViewModel
    let onDelete: () -> Void

    private var hasSelection: Bool { !viewModel.selectedIDs.isEmpty }

    private var sizeText: String {
        ByteFormatter.string(
            from: viewModel.selectedByteSize,
            estimated: viewModel.selectedHasEstimate
        )
    }

    var body: some View {
        VStack(spacing: 10) {
            topRow
            bottomRow
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    LinearGradient(
                        colors: [Color.white.opacity(0.06), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .ignoresSafeArea(edges: .bottom)
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(0.07))
                .frame(height: 0.6)
        }
        .animation(.easeInOut(duration: 0.2), value: hasSelection)
    }

    private var topRow: some View {
        HStack(spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: hasSelection ? "checkmark.circle.fill" : "circle.dashed")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(hasSelection ? AppTheme.accentStart : AppTheme.textTertiary)

                Text(hasSelection ? "已选 \(viewModel.selectedIDs.count) 项" : "未选择项目")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(hasSelection ? AppTheme.textPrimary : AppTheme.textSecondary)
                    .contentTransition(.numericText())

                if hasSelection {
                    Text("·")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(AppTheme.textTertiary)
                    Text(sizeText)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(AppTheme.accentStart)
                        .contentTransition(.numericText())
                }
            }

            Spacer(minLength: 6)

            Button {
                if viewModel.allSelected {
                    viewModel.clearSelection()
                } else {
                    viewModel.selectAllDisplayed()
                }
            } label: {
                Text(viewModel.allSelected ? "取消全选" : "全选")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.07)))
            }
            .buttonStyle(.plain)
            .disabled(viewModel.displayedItems.isEmpty)

            Button {
                viewModel.clearSelection()
            } label: {
                Text("清空")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(hasSelection ? AppTheme.textSecondary : AppTheme.textTertiary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(hasSelection ? 0.07 : 0.03)))
            }
            .buttonStyle(.plain)
            .disabled(!hasSelection)
        }
    }

    private var bottomRow: some View {
        HStack(spacing: 12) {
            Button(action: onDelete) {
                HStack(spacing: 6) {
                    if viewModel.isDeleting {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(Color.black.opacity(0.7))
                            .scaleEffect(0.7)
                            .frame(width: 14, height: 14)
                    } else {
                        Image(systemName: "trash")
                            .font(.system(size: 12.5, weight: .bold))
                    }
                    Text(viewModel.isDeleting ? "删除中…" : "删除所选")
                        .font(.system(size: 14.5, weight: .semibold))
                }
                .foregroundStyle(hasSelection ? Color.black.opacity(0.85) : Color.white.opacity(0.30))
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            hasSelection
                                ? AnyShapeStyle(AppTheme.dangerGradient)
                                : AnyShapeStyle(Color.white.opacity(0.06))
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(hasSelection ? 0 : 0.06), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .disabled(!hasSelection || viewModel.isDeleting)
        }
    }
}
