import SwiftUI

struct CollapsibleSectionHeader: View {
    let title: String
    let isExpanded: Bool
    var badgeText: String?
    var isTargeted = false
    let onToggle: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 8) {
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: isExpanded)
                    .frame(width: 12)
                    .accessibilityHidden(true)
                Text(title)
                Spacer()
                if isTargeted {
                    Text("松开以移到这里").font(.caption).foregroundStyle(Color.accentColor)
                } else if let badgeText {
                    Label(badgeText, systemImage: "eye").font(.caption)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(8)
            .background(.fill.quaternary.opacity(isHovered ? 1 : 0), in: .rect(cornerRadius: 8))
            .background(Color.accentColor.opacity(isTargeted ? 0.12 : 0), in: .rect(cornerRadius: 8))
            .overlay {
                if isTargeted {
                    RoundedRectangle(cornerRadius: 8).strokeBorder(Color.accentColor, lineWidth: 2)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(.rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            if isHovered != hovering { isHovered = hovering }
        }
        .accessibilityValue(isExpanded ? "已展开" : "已折叠")
        .accessibilityHint("点按切换展开或折叠")
    }
}
