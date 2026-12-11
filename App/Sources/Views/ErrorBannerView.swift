import SwiftUI

struct ErrorBannerView: View {
    let message: String
    let onDismiss: () -> Void
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            Text(message)
                .font(.callout)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("关闭", action: onDismiss)
                .controlSize(.small)
        }
        .padding(12)
        .background(reduceTransparency ? Color(nsColor: .controlBackgroundColor) : Color.yellow.opacity(0.15),
                    in: .rect(cornerRadius: 10))
        .overlay {
            if reduceTransparency || contrast == .increased {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(.secondary, lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}
