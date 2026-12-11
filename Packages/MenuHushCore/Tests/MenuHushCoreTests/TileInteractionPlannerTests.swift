import Testing
import MenuHushCore

struct TileInteractionPlannerTests {
    @Test(arguments: [
        (MenuSection.visible, false, MenuSection.hidden),
        (.hidden, false, .visible),
        (.alwaysHidden, false, .visible),
        (.visible, true, .alwaysHidden),
        (.hidden, true, .alwaysHidden),
        (.alwaysHidden, true, .visible)
    ])
    func tapTarget(source: MenuSection, optionHeld: Bool, expected: MenuSection) {
        #expect(TileInteractionPlanner.tapTarget(from: source, optionHeld: optionHeld) == expected)
    }

    @Test(arguments: [
        (MenuSection.visible as MenuSection?, [MenuSection.hidden]),
        (.hidden, [.visible]),
        (.alwaysHidden, [.visible, .hidden]),
        (nil, [.visible, .hidden])
    ])
    func dockTargets(source: MenuSection?, expected: [MenuSection]) {
        #expect(TileInteractionPlanner.dockTargets(excluding: source) == expected)
    }

    @Test(arguments: [
        (["b", "unknown", "a", "b"], ["b", "a"]),
        (["unknown"], []),
        ([], [])
    ])
    func acceptsKnownIDsOnceInDragOrder(ids: [String], expected: [String]) {
        #expect(TileInteractionPlanner.validDraggedIDs(ids, knownIDs: ["a", "b"]) == expected)
    }
}
