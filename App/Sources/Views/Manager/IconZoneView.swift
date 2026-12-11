import SwiftUI
import MenuHushCore

struct IconZoneView: View {
    // "Not running" is a process state, not a destination that can be assigned by dragging.
    let section: MenuSection?
    let rows: [AppRow]
    let dimmed: Bool
    let isDropEnabled: Bool
    let emptyText: String
    let namespace: Namespace.ID
    @State private var isTargeted = false
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)

    private var acceptsDrop: Bool { section != nil && isDropEnabled }

    var body: some View {
        LazyVGrid(columns: Self.columns, spacing: 8) {
            ForEach(rows) { row in
                IconTileView(row: row, icon: model.icon(for: row.id), dimmed: dimmed,
                             isDraggable: section != nil, namespace: namespace,
                             onTap: { optionHeld in animate { model.handleTileTap(for: row.id, optionHeld: optionHeld) } },
                             onMove: { target in animate { model.setSection(target, for: row.id) } })
            }
        }
        .frame(maxWidth: .infinity, minHeight: 72)
        .overlay {
            if rows.isEmpty {
                Text(isTargeted ? "松开以移到这里" : emptyText).font(.caption).foregroundStyle(.secondary)
                    .allowsHitTesting(false)
            }
        }
        .padding(8)
        .background(.fill.quaternary, in: .rect(cornerRadius: 10))
        .overlay(alignment: .bottomTrailing) {
            if isTargeted, rows.isEmpty == false {
                Text("松开以移到这里")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(reduceTransparency ? AnyShapeStyle(Color(nsColor: .controlBackgroundColor)) : AnyShapeStyle(.regularMaterial), in: .capsule)
                    .overlay {
                        if reduceTransparency { Capsule().strokeBorder(.separator, lineWidth: 1) }
                    }
                    .padding(8)
                    .allowsHitTesting(false)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 10).strokeBorder(Color.accentColor, lineWidth: 2)
                .opacity(isTargeted ? 1 : 0)
                .allowsHitTesting(false)
        }
        .dropDestination(for: String.self, isEnabled: acceptsDrop) { ids, _ in
            isTargeted = false
            guard let section else { return }
            let knownIDs = Set((model.presentRows + model.absentRows).map(\.id))
            animate {
                for id in TileInteractionPlanner.validDraggedIDs(ids, knownIDs: knownIDs) {
                    model.setSection(section, for: id)
                }
            }
        }
        .onDropSessionUpdated { session in
            let targeted = acceptsDrop && session.phase == .active
            if isTargeted != targeted { isTargeted = targeted }
        }
        .onChange(of: acceptsDrop) { _, enabled in
            if enabled == false, isTargeted { isTargeted = false }
        }
    }

    private func animate(_ change: () -> Void) {
        withAnimation(reduceMotion ? nil : .snappy) { change() }
    }
}
