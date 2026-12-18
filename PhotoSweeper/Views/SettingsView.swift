import SwiftUI
import Photos

/// 设置页：权限状态、缓存管理、重新扫描、关于
struct SettingsView: View {

    @ObservedObject var viewModel: LibraryViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var showClearCacheConfirm = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 14) {
                        permissionCard
                        cacheCard
                        actionCard
                        aboutCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                        .foregroundStyle(AppTheme.accentStart)
                }
            }
        }
        .preferredColorScheme(.dark)
        .alert("清空大小缓存？", isPresented: $showClearCacheConfirm) {
            Button("取消", role: .cancel) {}
            Button("清空并重扫", role: .destructive) {
                Task { await viewModel.clearSizeCacheAndRescan() }
            }
        } message: {
            Text("将删除本地保存的全部文件大小记录，并对相册重新做一次完整扫描。此操作不会影响相册内的照片与视频。")
        }
    }

    // MARK: - 卡片

    private var permissionCard: some View {
        card(title: "相册权限", icon: "lock.shield") {
            VStack(spacing: 10) {
                infoRow(label: "当前状态", value: permissionText, highlight: true)

                if viewModel.isLimitedAccess {
                    Text("「有限访问」模式下只能浏览你在系统面板中勾选的照片，建议切换到完整访问。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(AppTheme.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineSpacing(3)
                }

                HStack(spacing: 10) {
                    if viewModel.isLimitedAccess {
                        smallButton(title: "管理可访问照片", isPrimary: false) {
                            viewModel.presentLimitedPicker()
                        }
                    }
                    smallButton(title: "打开系统设置", isPrimary: true) {
                        viewModel.openSystemSettings()
                    }
                }
            }
        }
    }

    private var cacheCard: some View {
        card(title: "文件大小缓存", icon: "externaldrive") {
            VStack(spacing: 10) {
                infoRow(label: "已缓存条目", value: "\(viewModel.cacheCount) 条", highlight: false)
                infoRow(
                    label: "存储位置",
                    value: "Application Support/PhotoSweeper",
                    highlight: false
                )

                smallButton(title: "清空缓存并重新扫描", isPrimary: false) {
                    showClearCacheConfirm = true
                }
                .disabled(viewModel.isScanning)
            }
        }
    }

    private var actionCard: some View {
        card(title: "数据刷新", icon: "arrow.triangle.2.circlepath") {
            VStack(spacing: 10) {
                infoRow(label: "相册资源总数", value: "\(viewModel.allItems.count) 项", highlight: false)
                smallButton(title: viewModel.isScanning ? "扫描中…" : "重新扫描相册", isPrimary: true) {
                    Task { await viewModel.rescan() }
                }
                .disabled(viewModel.isScanning)
            }
        }
    }

    private var aboutCard: some View {
        card(title: "关于", icon: "info.circle") {
            VStack(alignment: .leading, spacing: 8) {
                infoRow(label: "版本", value: "1.0.0 (1)", highlight: false)

                Text("体积读取优先使用 PHAssetResource 的 fileSize 键（KVC 非公开接口），取不到时按像素估算并标注「≈」。该接口仅适用于自签名调试安装，请勿用于 App Store 分发。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(AppTheme.textTertiary)
                    .lineSpacing(3.5)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text("所有数据处理均在设备本地完成，App 不包含任何网络上传逻辑。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(AppTheme.textTertiary)
                    .lineSpacing(3.5)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - 组件

    private func card<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(AppTheme.accentStart)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer(minLength: 0)
            }

            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .fill(AppTheme.cardFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .strokeBorder(AppTheme.cardStroke, lineWidth: 1)
        )
    }

    private func infoRow(label: String, value: String, highlight: Bool) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 12.5))
                .foregroundStyle(AppTheme.textSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(highlight ? AppTheme.accentStart : AppTheme.textPrimary.opacity(0.85))
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    private func smallButton(title: String, isPrimary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(isPrimary ? Color.black.opacity(0.84) : AppTheme.textPrimary.opacity(0.85))
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isPrimary ? AnyShapeStyle(AppTheme.accentGradient) : AnyShapeStyle(Color.white.opacity(0.07)))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.white.opacity(isPrimary ? 0 : 0.07), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private var permissionText: String {
        switch viewModel.authorizationStatus {
        case .authorized: return "完整访问"
        case .limited: return "有限访问"
        case .denied: return "已拒绝"
        case .restricted: return "受限制"
        case .notDetermined: return "未决定"
        @unknown default: return "未知"
        }
    }
}
