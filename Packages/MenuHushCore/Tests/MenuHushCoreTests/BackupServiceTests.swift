import Foundation
import Testing
@testable import MenuHushCore

struct BackupServiceTests {
    @Test func firstBackupIsNeverOverwritten() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "MenuHushTests-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let backup = BackupService(directory: directory)
        #expect(try backup.loadOriginal() == nil)
        #expect(try backup.saveOriginalIfNeeded(Data([1, 2])))
        #expect(try backup.saveOriginalIfNeeded(Data([3, 4])) == false)
        #expect(try backup.loadOriginal() == Data([1, 2]))
    }
}
