import Foundation

public enum MenuSection: String, Codable, CaseIterable, Sendable, Identifiable {
    case visible, hidden, alwaysHidden
    public var id: String { rawValue }
    public var title: String {
        switch self { case .visible: "显示"; case .hidden: "隐藏"; case .alwaysHidden: "始终隐藏" }
    }
}
public struct Layout: Codable, Equatable, Sendable {
    public var sections: [String: MenuSection]
    public init(sections: [String: MenuSection] = [:]) { self.sections = sections }
    public func section(for bundleID: String) -> MenuSection? { sections[bundleID] }
}
public enum RevealDuration: Int, Codable, CaseIterable, Sendable, Identifiable {
    case seconds5 = 5, seconds10 = 10, seconds20 = 20, seconds30 = 30, untilClicked = 0
    public var id: Int { rawValue }
    public var duration: Duration? { self == .untilClicked ? nil : .seconds(rawValue) }
    public var title: String { self == .untilClicked ? "直到再次点击" : "\(rawValue) 秒" }
}
