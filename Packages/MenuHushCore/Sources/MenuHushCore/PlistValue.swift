import Foundation
import CoreFoundation

public enum PlistValue: Hashable, Sendable {
    case string(String), bool(Bool), integer(Int), real(Double), date(Date), data(Data)
    indirect case array([PlistValue])
    indirect case dictionary([String: PlistValue])

    // Foundation's untyped representation stays inside Core.
    init(propertyList: Any) throws(TrackedApplicationsError) {
        switch propertyList {
        case let value as String: self = .string(value)
        case let value as Data: self = .data(value)
        case let value as Date: self = .date(value)
        case let value as [Any]:
            var result: [PlistValue] = []
            for item in value { result.append(try PlistValue(propertyList: item)) }
            self = .array(result)
        case let value as [String: Any]:
            var result: [String: PlistValue] = [:]
            for (key, item) in value { result[key] = try PlistValue(propertyList: item) }
            self = .dictionary(result)
        case let number as NSNumber:
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                self = .bool(number.boolValue)
            } else if CFNumberIsFloatType(unsafeBitCast(number, to: CFNumber.self)) {
                self = .real(number.doubleValue)
            } else {
                self = .integer(number.intValue)
            }
        default: throw .unsupportedValue
        }
    }

    var propertyListObject: Any {
        switch self {
        case .string(let value): value
        case .bool(let value): NSNumber(value: value)
        case .integer(let value): NSNumber(value: value)
        case .real(let value): NSNumber(value: value)
        case .date(let value): value
        case .data(let value): value
        case .array(let values): values.map(\.propertyListObject)
        case .dictionary(let values): values.mapValues(\.propertyListObject)
        }
    }
}
