import AppKit
import SwiftUI
import MenuHushCore

struct IconTileView: View {
    let row: AppRow
    let icon: NSImage
    let dimmed: Bool
    let isDraggable: Bool
    let namespace: Namespace.ID
    let onTap: (_ optionHeld: Bool) -> Void
    let onMove: (MenuSection) -> Void
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if isDraggable {
            tileButton
                .matchedGeometryEffect(id: row.id, in: namespace)
                .draggable(containerItemID: row.id, containerNamespace: namespace)
        } else {
            tileButton
        }
    }

    private var tileButton: some View {
        Button {
            onTap(NSEvent.modifierFlags.contains(.option))
        } label: {
            VStack(spacing: 4) {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 32, height: 32)
                    .opacity(dimmed ? 0.5 : 1)
                    .overlay(alignment: .bottomTrailing) { iconBadge }
                    .accessibilityHidden(true)
                Text(row.name)
                    .font(.caption)
                    .foregroundStyle(dimmed ? .secondary : .primary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .padding(4)
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(.fill.tertiary.opacity(isHovered ? 1 : 0), in: .rect(cornerRadius: 8))
            .overlay(alignment: .topTrailing) {
                Image(systemName: row.section == .visible ? "eye.slash" : "eye")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(4)
                    .opacity(isHovered ? 1 : 0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            if isHovered != hovering { isHovered = hovering }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isHovered)
        .help(helpText)
        .contextMenu {
            ForEach(MenuSection.allCases) { section in
                Button(section == .visible ? "显示在菜单栏" : section.title) { onMove(section) }
                    .disabled(section == row.section)
            }
        }
        .accessibilityValue(statusText)
        .accessibilityHint(accessibilityHintText)
        .accessibilityAction(named: "显示在菜单栏") { onMove(.visible) }
        .accessibilityAction(named: "隐藏") { onMove(.hidden) }
        .accessibilityAction(named: "始终隐藏") { onMove(.alwaysHidden) }
    }

    @ViewBuilder private var iconBadge: some View {
        if let badgeSymbol {
            Image(systemName: badgeSymbol)
                .font(.caption2)
                .foregroundStyle(.primary)
                .frame(width: 14, height: 14)
                .background(reduceTransparency ? AnyShapeStyle(Color(nsColor: .controlBackgroundColor)) : AnyShapeStyle(.regularMaterial), in: .circle)
                .overlay { Circle().strokeBorder(.separator, lineWidth: 1) }
        }
    }

    private var badgeSymbol: String? {
        guard dimmed else { return row.detail == nil ? nil : "gearshape.fill" }
        switch row.section {
        case .visible: return "eye.fill"
        case .hidden: return "eye.slash.fill"
        case .alwaysHidden: return "nosign"
        }
    }

    private var statusText: String {
        if dimmed { return "未运行，当前分组：\(row.section.title)" }
        if let detail = row.detail { return "\(row.section.title)，\(detail)" }
        return row.section.title
    }

    private var accessibilityHintText: String {
        switch row.section {
        case .visible: "点按隐藏，按住 Option 点按始终隐藏"
        case .hidden: "点按显示在菜单栏，按住 Option 点按始终隐藏"
        case .alwaysHidden: "点按显示在菜单栏"
        }
    }

    private var helpText: String {
        let context = dimmed ? statusText : row.detail
        let name = context.map { "\(row.name)（\($0)）" } ?? row.name
        switch row.section {
        case .visible: return "\(name)：单击隐藏，⌥ 单击始终隐藏"
        case .hidden: return "\(name)：单击显示在菜单栏，⌥ 单击始终隐藏"
        case .alwaysHidden: return "\(name)：单击显示在菜单栏"
        }
    }
}
