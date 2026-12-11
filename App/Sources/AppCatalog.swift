import AppKit
import MenuHushCore

struct AppInfo: Equatable {
    let name: String
    let url: URL?
}

final class AppCatalog {
    private var icons: [String: NSImage] = [:]
    private var metadata: [String: AppInfo] = [:]

    func info(for app: TrackedApp, runningByBundle: [String: URL]) -> AppInfo {
        if let cached = metadata[app.id] {
            if cached.url != nil { return cached }
            let hasRunningOwner = app.itemOwners.contains { owner in
                guard case .bundle(let id) = owner else { return false }
                return runningByBundle[id] != nil
            }
            if runningByBundle[app.id] == nil && !hasRunningOwner { return cached }
        }
        let workspace = NSWorkspace.shared
        var url = workspace.urlForApplication(withBundleIdentifier: app.id) ?? runningByBundle[app.id]
        if url == nil {
            for case let .bundle(id) in app.itemOwners where id != app.id {
                url = workspace.urlForApplication(withBundleIdentifier: id) ?? runningByBundle[id]
                if url != nil { break }
            }
        }
        if url == nil {
            for case let .adhocBinary(executable) in app.itemOwners where executable.isFileURL {
                url = enclosingApp(of: executable)
                if url != nil { break }
            }
        }
        let result: AppInfo
        if let url {
            let bundle = Bundle(url: url)
            let name = bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                ?? bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String
                ?? url.deletingPathExtension().lastPathComponent
            result = AppInfo(name: name, url: url)
        } else {
            let name = app.id.split(separator: ".").last.map(String.init) ?? app.id
            result = AppInfo(name: name, url: nil)
        }
        metadata[app.id] = result
        icons.removeValue(forKey: app.id)
        return result
    }

    private func enclosingApp(of url: URL) -> URL? {
        var directory = url.deletingLastPathComponent()
        while directory.pathComponents.count > 1 {
            if directory.pathExtension.lowercased() == "app" { return directory }
            directory.deleteLastPathComponent()
        }
        return nil
    }

    private func iconURL(for url: URL) -> URL {
        guard url.path.contains(".app/Contents/"), var host = enclosingApp(of: url) else { return url }
        let bundle = Bundle(url: url)
        if ["CFBundleIconName", "CFBundleIconFile", "CFBundleIcons"].contains(where: {
            bundle?.object(forInfoDictionaryKey: $0) != nil
        }) { return url }
        while let outer = enclosingApp(of: host) { host = outer }
        return host
    }

    func icon(for app: TrackedApp, runningByBundle: [String: URL]) -> NSImage {
        let info = info(for: app, runningByBundle: runningByBundle)
        if let cached = icons[app.id] { return cached }
        let raw = info.url.map { NSWorkspace.shared.icon(forFile: iconURL(for: $0).path) }
            ?? cachedIcon(for: app.id)
        let image = (raw.copy() as? NSImage) ?? raw
        if image !== raw { image.size = NSSize(width: 32, height: 32) }
        icons[app.id] = image
        return image
    }

    func cachedIcon(for bundleID: String) -> NSImage {
        icons[bundleID] ?? NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil) ?? NSImage()
    }

    func invalidateMetadata(for id: String) {
        metadata.removeValue(forKey: id)
        icons.removeValue(forKey: id)
    }

    func runningProcesses() -> [RunningProcess] {
        NSWorkspace.shared.runningApplications.map {
            RunningProcess(bundleID: $0.bundleIdentifier, executableURL: $0.executableURL, bundleURL: $0.bundleURL)
        }
    }
}
