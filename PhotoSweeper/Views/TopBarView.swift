import SwiftUI

/// 胶囊按钮
struct PillButton: View {
    let title: String
    var systemImage: String? = nil
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 10.5, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 13, weight: .medium))
            }
            .foregroundStyle(isActive ? Color.black.opacity(0.84) : AppTheme.textSecondary)
            .padding(.horizontal, 13)
            .padding(.vertical, 7.5)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? AnyShapeStyle(AppTheme.accentGradient) : AnyShapeStyle(Color.white.opacity(0.065)))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(isActive ? 0 : 0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.22), value: isActive)
    }
}

/// 顶部栏：标题 + 筛选胶囊组 + 排序菜单
struct TopBarView: View {

    @ObservedObject var viewModel: LibraryViewModel

    private var subtitle: String {
        let count = viewModel.displayedItems.count
        let size = ByteFormatter.string(from: viewModel.displayedByteSize)
        return "当前 \(count) 项 · \(size)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            header
            filterRow
            sortRow
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 12)
        .background(
            LinearGradient(
                colors: [AppTheme.backgroundTop.opacity(0.96), AppTheme.backgroundTop.opacity(0.0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        )
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("相册清理")
                    .font(.system(size: 25, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)

                Text(subtitle)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer(minLength: 8)

            Button {
                viewModel.showSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(width: 38, height: 38)
                    .background(
                        Circle().fill(Color.white.opacity(0.07))
                    )
                    .overlay(
                        Circle().strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FilterOption.allCases) { option in
                    PillButton(
                        title: option.title,
                        systemImage: option.symbol,
                        isActive: viewModel.filterOption == option
                    ) {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            viewModel.filterOption = option
                        }
                    }
                }
            }
            .padding(.horizontal, 1)
        }
    }

    private var sortRow: some View {
        HStack(spacing: 10) {
            Menu {
                ForEach(SortOption.allCases) { option in
                    Button {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            viewModel.sortOption = option
                        }
                    } label: {
                        Label(option.title, systemImage: option.symbol)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 10.5, weight: .bold))
                    Text(viewModel.sortOption.title)
                        .font(.system(size: 12.5, weight: .medium))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .bold))
                        .opacity(0.7)
                }
                .foregroundStyle(AppTheme.textPrimary.opacity(0.9))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.055))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.075), lineWidth: 1)
                )
            }

            Spacer(minLength: 0)

            if viewModel.isLimitedAccess {
                Text("有限访问")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(AppTheme.accentStart.opacity(0.92))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule().fill(AppTheme.accentStart.opacity(0.12))
                    )
            }
        }
    }
}
