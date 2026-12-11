import SwiftUI

struct SettingsRootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 12) {
            if let message = model.errorMessage {
                ErrorBannerView(message: message) { model.errorMessage = nil }
                    .padding([.top, .horizontal], 16)
            }
            if let message = model.settingsErrorMessage {
                ErrorBannerView(message: message) { model.settingsErrorMessage = nil }
                    .padding(.horizontal, 16)
                    .padding(.top, model.errorMessage == nil ? 16 : 0)
            }
            if model.access == .granted {
                GeneralTabView()
            } else { PermissionView() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
