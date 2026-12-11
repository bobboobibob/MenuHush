import Foundation

@MainActor
public final class LayoutStore {
    private let defaults: UserDefaults
    private var cachedLayout: Layout?
    private var cachedRevealDuration: RevealDuration?
    private var cachedRevealInProgress: Bool?

    public init(defaults: UserDefaults) { self.defaults = defaults }

    public var layout: Layout {
        get {
            if let cachedLayout { return cachedLayout }
            let value = defaults.data(forKey: "menuhush.layout.v1").flatMap {
                try? JSONDecoder().decode(Layout.self, from: $0)
            } ?? Layout()
            cachedLayout = value
            return value
        }
        set {
            guard newValue != layout, let data = try? JSONEncoder().encode(newValue) else { return }
            defaults.set(data, forKey: "menuhush.layout.v1")
            cachedLayout = newValue
        }
    }
    public var revealDuration: RevealDuration {
        get {
            if let cachedRevealDuration { return cachedRevealDuration }
            let raw = defaults.object(forKey: "menuhush.revealDuration") as? Int
            let duration = raw.flatMap(RevealDuration.init(rawValue:)) ?? .seconds10
            cachedRevealDuration = duration
            return duration
        }
        set {
            guard newValue != revealDuration else { return }
            defaults.set(newValue.rawValue, forKey: "menuhush.revealDuration")
            cachedRevealDuration = newValue
        }
    }
    public var revealInProgress: Bool {
        get {
            if let cachedRevealInProgress { return cachedRevealInProgress }
            let value = defaults.bool(forKey: "menuhush.revealInProgress")
            cachedRevealInProgress = value
            return value
        }
        set {
            guard newValue != revealInProgress else { return }
            defaults.set(newValue, forKey: "menuhush.revealInProgress")
            cachedRevealInProgress = newValue
        }
    }
}
