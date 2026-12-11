import AppKit
import SwiftUI
import MenuHushCore

struct DragDropDockView: View {
    let targets: [MenuSection]
    let onDrop: ([String], MenuSection) -> Void

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(targets) { section in
                    DockTargetSlot(section: section) { ids in onDrop(ids, section) }
                }
            }
        }
    }
}

private struct DockTargetSlot: View {
    let section: MenuSection
    let onDrop: ([String]) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var isTargeted = false

    private let shape = RoundedRectangle(cornerRadius: 10)

    var body: some View {
        slot
            .overlay {
                shape.strokeBorder(Color.accentColor, lineWidth: 2)
                    .opacity(isTargeted ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .contentShape(shape)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isTargeted)
            .dropDestination(for: String.self) { ids, _ in
                isTargeted = false
                onDrop(ids)
            }
            .onDropSessionUpdated { session in
                let targeted = session.phase == .entering || session.phase == .active
                if targeted != isTargeted { isTargeted = targeted }
            }
    }

    @ViewBuilder
    private var slot: some View {
        let label = VStack(spacing: 4) {
            Image(systemName: symbol).accessibilityHidden(true)
            Text(title).font(.caption.weight(.medium)).lineLimit(1)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)

        if reduceTransparency {
            label
                .background(Color.accentColor.opacity(isTargeted ? 0.2 : 0), in: shape)
                .background(Color(nsColor: .controlBackgroundColor), in: shape)
                .overlay { shape.strokeBorder(Color(nsColor: .separatorColor), lineWidth: 1) }
        } else {
            label.glassEffect(isTargeted ? .regular.tint(.accentColor.opacity(0.28)) : .regular, in: shape)
        }
    }

    private var symbol: String {
        switch section {
        case .visible: "eye"
        case .hidden: "eye.slash"
        case .alwaysHidden: "eye.slash.circle"
        }
    }

    private var title: String {
        switch section {
        case .visible: isTargeted ? "松开以显示" : "显示在菜单栏"
        case .hidden: isTargeted ? "松开以隐藏" : "隐藏"
        case .alwaysHidden: isTargeted ? "松开以始终隐藏" : "始终隐藏"
        }
    }
}
