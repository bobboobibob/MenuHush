import Foundation

public struct RunningProcess: Hashable, Sendable {
    public let bundleID: String?
    public let executableURL: URL?
    public let bundleURL: URL?

    public init(bundleID: String?, executableURL: URL?, bundleURL: URL?) {
        self.bundleID = bundleID
        self.executableURL = executableURL
        self.bundleURL = bundleURL
    }
}

public enum PresenceMatch: Hashable, Sendable {
    case app, helper, adhocBinary
}

public enum PresenceResolver {
    /// Matches recorded apps to a process snapshot; this does not prove an icon is currently drawn.
    public static func resolve(apps: [TrackedApp], running: [RunningProcess]) -> [String: PresenceMatch] {
        var byBundle: [String: [RunningProcess]] = [:]
        var executablePaths: Set<String> = []
        let needsAdhocPaths = apps.contains { app in
            app.itemOwners.contains { if case .adhocBinary = $0 { true } else { false } }
        }
        var pathCache: [URL: String] = [:]
        func canonicalPath(_ url: URL) -> String {
            if let cached = pathCache[url] { return cached }
            let path = url.standardizedFileURL.resolvingSymlinksInPath().path
            pathCache[url] = path
            return path
        }
        for process in running {
            if let id = process.bundleID { byBundle[id, default: []].append(process) }
            if needsAdhocPaths, let url = process.executableURL, url.isFileURL {
                executablePaths.insert(canonicalPath(url))
            }
        }
        // Precompute once so multiple matching processes never make a helper outrank its main app.
        let bundleMatches: [String: PresenceMatch] = byBundle.mapValues { processes in
            processes.contains { process in
                process.bundleURL?.standardizedFileURL.path.contains(".app/Contents/") != true
            } ? .app : .helper
        }
        var result: [String: PresenceMatch] = [:]
        for app in apps {
            if let match = bundleMatches[app.id] {
                result[app.id] = match
                continue
            }
            if app.itemOwners.contains(where: { owner in
                guard case .bundle(let id) = owner, id != app.id else { return false }
                return byBundle[id] != nil
            }) {
                result[app.id] = .helper
                continue
            }
            if needsAdhocPaths, app.itemOwners.contains(where: { owner in
                guard case .adhocBinary(let url) = owner, url.isFileURL else { return false }
                return executablePaths.contains(canonicalPath(url))
            }) {
                result[app.id] = .adhocBinary
            }
        }
        return result
    }

}
