import Foundation
import Testing
@testable import MenuHushCore

struct TrackedApplicationsDocumentTests {
    @Test func parsesOwners() throws {
        let doc = try TrackedApplicationsDocument(data: Fixtures.sampleData())
        #expect(doc.apps.map(\.id) == [Fixtures.alpha, Fixtures.beta, "com.example.adhoc"])
        #expect(doc.apps.map(\.isAllowed) == [true, false, true])
        #expect(doc.apps[1].itemOwners == [.bundle("com.example.beta.helper")])
        let url = try #require(URL(string: "file:///Applications/Adhoc.app/Contents/MacOS/Adhoc"))
        #expect(doc.apps[2].itemOwners == [.adhocBinary(url)])
    }

    @Test func roundTripPreservesUnknown() throws {
        let doc = try TrackedApplicationsDocument(data: Fixtures.sampleData())
        #expect(try TrackedApplicationsDocument(data: doc.encoded()) == doc)
        #expect(try doc.encoded().starts(with: Data("bplist00".utf8)))
    }

    @Test func changesOnlyAllowed() throws {
        let original = try Fixtures.sampleData()
        var doc = try TrackedApplicationsDocument(data: original)
        #expect(doc.setAllowed(false, for: [Fixtures.alpha, Fixtures.beta, "missing"]) == [Fixtures.alpha])
        var expected = try #require(PropertyListSerialization.propertyList(from: original, format: nil) as? [Any])
        var record = try #require(expected[1] as? [String: Any])
        record["isAllowed"] = false
        expected[1] = record
        let encoded = try doc.encoded()
        #expect(try PlistValue(propertyList: PropertyListSerialization.propertyList(from: encoded, format: nil)) == PlistValue(propertyList: expected))
        #expect(try TrackedApplicationsDocument(data: encoded).apps[0].isAllowed == false)
    }

    @Test(arguments: [
        (PlistValue.dictionary([:]), TrackedApplicationsError.notAnArray),
        (.array([.string("odd")]), .oddElementCount(1)),
        (.array([Fixtures.key("x"), .dictionary([:])]), .invalidValue(index: 1)),
        (.array([Fixtures.key("x"), .dictionary(["isAllowed": .string("true")])]), .invalidValue(index: 1)),
        (.array([Fixtures.key("x"), .dictionary(["isAllowed": .integer(1)])]), .invalidValue(index: 1)),
        (.array([Fixtures.key("x"), .dictionary(["isAllowed": .bool(true)]), Fixtures.key("x"), .dictionary(["isAllowed": .bool(false)])]), .duplicateBundleID("x"))
    ])
    func rejectsInvalidStructure(value: PlistValue, error: TrackedApplicationsError) throws {
        let data = try Fixtures.data(value)
        #expect(throws: error) { try TrackedApplicationsDocument(data: data) }
    }

    @Test func rejectsInvalidBytes() {
        #expect(throws: TrackedApplicationsError.notPropertyList) { try TrackedApplicationsDocument(data: Data([0, 1, 2])) }
    }

    @Test func preservesAllScalarTypes() throws {
        let value: PlistValue = .array([.bool(true), .integer(1), .real(1.5), .date(Date(timeIntervalSince1970: 123)), .data(Data([1])), .string("text")])
        #expect(try PlistValue(propertyList: value.propertyListObject) == value)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MENUHUSH_REAL_SAMPLE"] != nil))
    func realBackupRoundTrip() throws {
        let path = try #require(ProcessInfo.processInfo.environment["MENUHUSH_REAL_SAMPLE"])
        let doc = try TrackedApplicationsDocument(data: Data(contentsOf: URL(fileURLWithPath: path)))
        #expect(doc.apps.isEmpty == false)
        #expect(try TrackedApplicationsDocument(data: doc.encoded()) == doc)
    }
}
