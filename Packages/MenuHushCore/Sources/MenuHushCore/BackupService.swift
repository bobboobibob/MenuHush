import Foundation

public struct BackupService: Sendable {
    private let directory: URL
    public init(directory: URL) { self.directory = directory }
    public var originalBackupURL: URL { directory.appending(path: "trackedApplications.original.bplist") }

    @discardableResult
    public func saveOriginalIfNeeded(_ data: Data) throws -> Bool {
        guard FileManager.default.fileExists(atPath: originalBackupURL.path) == false else { return false }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: originalBackupURL, options: .atomic)
        return true
    }

    public func loadOriginal() throws -> Data? {
        guard FileManager.default.fileExists(atPath: originalBackupURL.path) else { return nil }
        return try Data(contentsOf: originalBackupURL)
    }
}
