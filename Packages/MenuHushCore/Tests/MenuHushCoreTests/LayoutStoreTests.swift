import Foundation
import Testing
@testable import MenuHushCore

@MainActor
struct LayoutStoreTests {
    @Test func persistsAllProperties() throws {
        let name = "menuhush-test-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = LayoutStore(defaults: defaults)
        #expect(store.revealDuration == .seconds10)
        #expect(store.revealInProgress == false)
        store.layout = Layout(sections: ["a": .alwaysHidden])
        store.revealDuration = .untilClicked
        store.revealInProgress = true
        let reloaded = LayoutStore(defaults: defaults)
        #expect(reloaded.layout == store.layout)
        #expect(reloaded.revealDuration == .untilClicked)
        #expect(reloaded.revealInProgress)
    }
    @Test func corruptedLayoutIsRetainedButNotUsed() throws {
        let name = "menuhush-test-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let data = Data("broken".utf8)
        defaults.set(data, forKey: "menuhush.layout.v1")
        defaults.set(1234, forKey: "menuhush.revealDuration")
        let store = LayoutStore(defaults: defaults)
        #expect(store.layout == Layout())
        #expect(defaults.data(forKey: "menuhush.layout.v1") == data)
        #expect(store.revealDuration == .seconds10)
    }
    @Test func skipsRedundantWritesWhenValuesUnchanged() throws {
        let name = "menuhush-test-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let data = Data("broken".utf8)
        defaults.set(data, forKey: "menuhush.layout.v1")
        let store = LayoutStore(defaults: defaults)
        store.layout = Layout()
        store.revealDuration = .seconds10
        store.revealInProgress = false
        #expect(defaults.data(forKey: "menuhush.layout.v1") == data)
        #expect(defaults.object(forKey: "menuhush.revealDuration") == nil)
        #expect(defaults.object(forKey: "menuhush.revealInProgress") == nil)
        store.layout = Layout(sections: ["changed": .hidden])
        #expect(LayoutStore(defaults: defaults).layout == store.layout)
    }
    @Test(arguments: RevealDuration.allCases)
    func durationOptions(duration: RevealDuration) {
        #expect(duration.duration == (duration == .untilClicked ? nil : .seconds(duration.rawValue)))
        #expect(duration.title.isEmpty == false)
    }
}
