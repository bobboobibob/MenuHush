import Foundation
import Testing
@testable import MenuHushCore

struct PresenceResolverTests {
    struct Scenario: Sendable {
        let owners: [ItemOwner]
        let processes: [RunningProcess]
        let expected: PresenceMatch?
    }

    private static func process(_ id: String?, bundle: String? = nil, executable: String? = nil) -> RunningProcess {
        RunningProcess(bundleID: id, executableURL: executable.map { URL(fileURLWithPath: $0) },
                       bundleURL: bundle.map { URL(fileURLWithPath: $0) })
    }

    @Test(arguments: [
        Scenario(owners: [], processes: [process("com.example.editor", bundle: "/Applications/Editor.app")], expected: .app),
        Scenario(owners: [], processes: [process("com.example.editor", bundle: "/Applications/Editor.app/Contents/Frameworks/EditorTrayHelper.app")], expected: .helper),
        Scenario(owners: [], processes: [
            process("com.example.editor", bundle: "/Applications/Editor.app/Contents/Frameworks/Helper.app"),
            process("com.example.editor", bundle: "/Applications/Editor.app")
        ], expected: .app),
        Scenario(owners: [.bundle("com.example.capture.helper")], processes: [process("com.example.capture.helper")], expected: .helper),
        Scenario(owners: [.unknown], processes: [], expected: nil),
        Scenario(owners: [], processes: [process("unrelated")], expected: nil),
        Scenario(owners: [.bundle("com.example.editor")], processes: [], expected: nil),
        Scenario(owners: [.unknown], processes: [process(nil)], expected: nil),
        Scenario(owners: [], processes: [process("com.example.editor")], expected: .app),
        Scenario(owners: [.bundle("helper")], processes: [
            process("helper"), process("com.example.editor", bundle: "/Applications/A.app")
        ], expected: .app),
        Scenario(owners: [.bundle("helper"), .adhocBinary(URL(fileURLWithPath: "/tmp/X.app/Contents/MacOS/X"))],
                 processes: [process("helper"), process(nil, executable: "/tmp/X.app/Contents/MacOS/X")], expected: .helper)
    ])
    func resolvesByPriority(scenario: Scenario) {
        let app = TrackedApp(bundleID: "com.example.editor", isAllowed: false, itemOwners: scenario.owners)
        #expect(PresenceResolver.resolve(apps: [app], running: scenario.processes)[app.id] == scenario.expected)
        #expect(PresenceResolver.resolve(apps: [app], running: scenario.processes.reversed())[app.id] == scenario.expected)
    }

    @Test func resolvesSymlinkedExecutable() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "MenuHushPresence-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let executable = directory.appending(path: "X.app/Contents/MacOS/X")
        try FileManager.default.createDirectory(at: executable.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data([0]).write(to: executable)
        let alias = directory.appending(path: "Alias.app")
        try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: directory.appending(path: "X.app"))
        let app = TrackedApp(bundleID: "adhoc", isAllowed: true, itemOwners: [.adhocBinary(executable)])
        let running = RunningProcess(bundleID: nil, executableURL: alias.appending(path: "Contents/MacOS/X"), bundleURL: nil)
        let other = TrackedApp(bundleID: "other", isAllowed: true, itemOwners: [.adhocBinary(executable)])
        #expect(PresenceResolver.resolve(apps: [app, other], running: [running, running]) ==
                ["adhoc": .adhocBinary, "other": .adhocBinary])
    }

    @Test func returnsOnlyPresentAppsInMixedList() {
        let apps = [
            TrackedApp(bundleID: "main", isAllowed: true, itemOwners: []),
            TrackedApp(bundleID: "background", isAllowed: false, itemOwners: [.bundle("helper")]),
            TrackedApp(bundleID: "absent", isAllowed: true, itemOwners: [.unknown])
        ]
        let result = PresenceResolver.resolve(apps: apps, running: [
            Self.process("main", executable: "/Applications/Main.app/Contents/MacOS/Main"), Self.process("helper")
        ])
        #expect(result == ["main": .app, "background": .helper])
    }
}
