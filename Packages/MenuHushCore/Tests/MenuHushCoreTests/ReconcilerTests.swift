import Testing
@testable import MenuHushCore

struct ReconcilerTests {
    struct Case: Sendable {
        let section: MenuSection?
        let allowed: Bool
        let protected: Bool
        let adoptSection: MenuSection
        let enforcedSection: MenuSection
        let allow: Bool
        let deny: Bool
    }
    @Test(arguments: [
        Case(section: .hidden, allowed: false, protected: true, adoptSection: .visible, enforcedSection: .visible, allow: true, deny: false),
        Case(section: nil, allowed: true, protected: false, adoptSection: .visible, enforcedSection: .visible, allow: false, deny: false),
        Case(section: nil, allowed: false, protected: false, adoptSection: .hidden, enforcedSection: .hidden, allow: false, deny: false),
        Case(section: .visible, allowed: false, protected: false, adoptSection: .hidden, enforcedSection: .visible, allow: true, deny: false),
        Case(section: .hidden, allowed: true, protected: false, adoptSection: .visible, enforcedSection: .hidden, allow: false, deny: true),
        Case(section: .alwaysHidden, allowed: true, protected: false, adoptSection: .visible, enforcedSection: .alwaysHidden, allow: false, deny: true),
        Case(section: .alwaysHidden, allowed: false, protected: false, adoptSection: .alwaysHidden, enforcedSection: .alwaysHidden, allow: false, deny: false),
        Case(section: .hidden, allowed: false, protected: false, adoptSection: .hidden, enforcedSection: .hidden, allow: false, deny: false),
        Case(section: .visible, allowed: true, protected: false, adoptSection: .visible, enforcedSection: .visible, allow: false, deny: false)
    ], [ReconcileMode.adoptSystem, .enforceLayout])
    func followsRuleTable(test: Case, mode: ReconcileMode) {
        var layout = Layout(sections: ["absent": .alwaysHidden])
        layout.sections["app"] = test.section
        let result = Reconciler.reconcile(layout: layout, apps: [TrackedApp(bundleID: "app", isAllowed: test.allowed, itemOwners: [])],
                                          protected: test.protected ? ["app"] : [], mode: mode)
        let enforcing = mode == .enforceLayout
        #expect(result.layout.section(for: "app") == (enforcing ? test.enforcedSection : test.adoptSection))
        #expect(result.layout.section(for: "absent") == .alwaysHidden)
        #expect(result.allow == ((enforcing || test.protected) && test.allow ? ["app"] : []))
        #expect(result.deny == (enforcing && test.deny ? ["app"] : []))
    }
    @Test(arguments: [false, true])
    func revealIncludesOnlyExistingGroups(includeAll: Bool) throws {
        let apps = try TrackedApplicationsDocument(data: Fixtures.sampleData()).apps
        let layout = Layout(sections: [Fixtures.alpha: .hidden, Fixtures.beta: .alwaysHidden, "missing": .hidden])
        #expect(Reconciler.revealTargets(layout: layout, apps: apps, includeAlwaysHidden: includeAll) == (includeAll ? [Fixtures.alpha, Fixtures.beta] : [Fixtures.alpha]))
    }
    @Test(arguments: [Set<String>(), [Fixtures.alpha]])
    func concealExcludesProtectedAndAbsent(protected: Set<String>) throws {
        let apps = try TrackedApplicationsDocument(data: Fixtures.sampleData()).apps
        let layout = Layout(sections: [Fixtures.alpha: .hidden, Fixtures.beta: .alwaysHidden, "missing": .hidden])
        #expect(Reconciler.concealTargets(layout: layout, apps: apps, protected: protected) == Set([Fixtures.alpha, Fixtures.beta]).subtracting(protected))
    }
}
