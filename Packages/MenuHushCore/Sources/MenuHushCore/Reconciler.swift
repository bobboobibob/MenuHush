public enum ReconcileMode: Sendable { case adoptSystem, enforceLayout }

public struct ReconcileResult: Equatable, Sendable {
    public var layout: Layout
    public var allow: Set<String>
    public var deny: Set<String>
}
public enum Reconciler {
    public static func reconcile(layout: Layout, apps: [TrackedApp], protected: Set<String>, mode: ReconcileMode) -> ReconcileResult {
        var result = ReconcileResult(layout: layout, allow: [], deny: [])
        for app in apps {
            if protected.contains(app.id) {
                result.layout.sections[app.id] = .visible
                if app.isAllowed == false { result.allow.insert(app.id) }
                continue
            }
            guard let section = layout.section(for: app.id) else {
                result.layout.sections[app.id] = app.isAllowed ? .visible : .hidden
                continue
            }
            guard (section == .visible) != app.isAllowed else { continue }
            switch mode {
            case .adoptSystem: result.layout.sections[app.id] = app.isAllowed ? .visible : .hidden
            case .enforceLayout:
                if section == .visible { result.allow.insert(app.id) }
                else { result.deny.insert(app.id) }
            }
        }
        return result
    }

    public static func revealTargets(layout: Layout, apps: [TrackedApp], includeAlwaysHidden: Bool) -> Set<String> {
        Set(apps.compactMap { app in
            let section = layout.section(for: app.id)
            return section == .hidden || includeAlwaysHidden && section == .alwaysHidden ? app.id : nil
        })
    }

    public static func concealTargets(layout: Layout, apps: [TrackedApp], protected: Set<String>) -> Set<String> {
        Set(apps.compactMap { app in
            let section = layout.section(for: app.id)
            return (section == .hidden || section == .alwaysHidden) && protected.contains(app.id) == false ? app.id : nil
        })
    }
}
