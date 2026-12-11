import Foundation

public enum ItemOwner: Hashable, Sendable {
    case bundle(String), adhocBinary(URL), unknown
}

public struct TrackedApp: Hashable, Sendable, Identifiable {
    public let bundleID: String
    public let isAllowed: Bool
    public let itemOwners: [ItemOwner]
    public var id: String { bundleID }
}

public enum TrackedApplicationsError: Error, Equatable, Sendable {
    case notPropertyList, notAnArray, oddElementCount(Int), invalidValue(index: Int)
    case duplicateBundleID(String), unsupportedValue, encodingFailed
}

public struct TrackedApplicationsDocument: Equatable, Sendable {
    private var elements: [PlistValue]
    public private(set) var apps: [TrackedApp]

    public init(data: Data) throws(TrackedApplicationsError) {
        let raw: Any
        do { raw = try PropertyListSerialization.propertyList(from: data, format: nil) }
        catch { throw .notPropertyList }
        guard case .array(let elements) = try PlistValue(propertyList: raw) else { throw .notAnArray }
        guard elements.count.isMultiple(of: 2) else { throw .oddElementCount(elements.count) }
        self.elements = elements
        var apps: [TrackedApp] = []
        var seen: Set<String> = []
        for index in stride(from: 0, to: elements.count, by: 2) {
            guard case .dictionary(let record) = elements[index + 1],
                  case .bool(let allowed) = record["isAllowed"] else { throw .invalidValue(index: index + 1) }
            guard let id = Self.bundleID(elements[index]) else { continue }
            guard seen.insert(id).inserted else { throw .duplicateBundleID(id) }
            let owners: [ItemOwner]
            if case .array(let locations) = record["menuItemLocations"] {
                owners = locations.map(Self.owner)
            } else { owners = [] }
            apps.append(TrackedApp(bundleID: id, isAllowed: allowed, itemOwners: owners))
        }
        self.apps = apps
    }

    public mutating func setAllowed(_ allowed: Bool, for bundleIDs: Set<String>) -> Set<String> {
        var changed: Set<String> = []
        for index in stride(from: 0, to: elements.count, by: 2) {
            guard let id = Self.bundleID(elements[index]), bundleIDs.contains(id),
                  case .dictionary(var record) = elements[index + 1],
                  record["isAllowed"] != .bool(allowed) else { continue }
            record["isAllowed"] = .bool(allowed)
            elements[index + 1] = .dictionary(record)
            changed.insert(id)
        }
        apps = apps.map { app in
            TrackedApp(bundleID: app.bundleID, isAllowed: changed.contains(app.id) ? allowed : app.isAllowed,
                       itemOwners: app.itemOwners)
        }
        return changed
    }

    public func encoded() throws(TrackedApplicationsError) -> Data {
        do {
            return try PropertyListSerialization.data(fromPropertyList: PlistValue.array(elements).propertyListObject,
                                                       format: .binary, options: 0)
        } catch { throw .encodingFailed }
    }

    private static func bundleID(_ value: PlistValue) -> String? {
        guard case .dictionary(let outer) = value, outer.count == 1,
              case .dictionary(let inner) = outer["bundle"], inner.count == 1,
              case .string(let id) = inner["_0"] else { return nil }
        return id
    }

    private static func owner(_ value: PlistValue) -> ItemOwner {
        if let id = bundleID(value) { return .bundle(id) }
        if case .dictionary(let outer) = value, outer.count == 1,
           case .dictionary(let inner) = outer["adhocBinary"], inner.count == 1,
           case .dictionary(let location) = inner["_0"],
           case .string(let path) = location["relative"], let url = URL(string: path) {
            return .adhocBinary(url)
        }
        return .unknown
    }
}
