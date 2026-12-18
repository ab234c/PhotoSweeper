import SwiftUI

/// 根视图：按授权状态分流
struct RootView: View {

    @StateObject private var viewModel = LibraryViewModel()
    @Environment(\.scenePhase) private var scenePhase

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { viewModel.alertMessage != nil },
            set: { newValue in if !newValue { viewModel.alertMessage = nil } }
        )
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            content
        }
        .preferredColorScheme(.dark)
        .task { await viewModel.prepare() }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                viewModel.refreshAuthorizationStatus()
            }
        }
        .sheet(isPresented: $viewModel.showSettings) {
            SettingsView(viewModel: viewModel)
        }
        .alert("提示", isPresented: alertBinding) {
            Button("知道了", role: .cancel) { viewModel.alertMessage = nil }
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.authorizationStatus {
        case .authorized, .limited:
            GalleryView(viewModel: viewModel)
        case .notDetermined:
            LaunchPlaceholderView()
        default:
            PermissionGuideView(onOpenSettings: { viewModel.openSystemSettings() })
        }
    }
}
