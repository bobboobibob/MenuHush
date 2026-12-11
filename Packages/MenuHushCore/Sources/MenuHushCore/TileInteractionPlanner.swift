public enum TileInteractionPlanner {
    public static func tapTarget(from current: MenuSection, optionHeld: Bool) -> MenuSection {
        if optionHeld {
            current == .alwaysHidden ? .visible : .alwaysHidden
        } else {
            current == .visible ? .hidden : .visible
        }
    }

    public static func dockTargets(excluding sourceSection: MenuSection?) -> [MenuSection] {
        [MenuSection.visible, .hidden].filter { $0 != sourceSection }
    }

    public static func validDraggedIDs(_ draggedIDs: [String], knownIDs: Set<String>) -> [String] {
        var seen = Set<String>()
        return draggedIDs.filter { knownIDs.contains($0) && seen.insert($0).inserted }
    }
}
