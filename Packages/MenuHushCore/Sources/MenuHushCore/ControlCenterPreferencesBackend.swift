import Foundation
import CoreFoundation
import Darwin

public struct ControlCenterPreferencesBackend: PreferencesBackend {
    private typealias CopyFunction = @convention(c) (CFString, CFString, CFString, CFString, CFString) -> Unmanaged<CFPropertyList>?
    private typealias SetFunction = @convention(c) (CFString, CFPropertyList?, CFString, CFString, CFString, CFString) -> Void
    private typealias SynchronizeFunction = @convention(c) (CFString, CFString, CFString, CFString) -> DarwinBoolean
    private struct Symbols: Sendable {
        let copy: CopyFunction
        let set: SetFunction
        let synchronize: SynchronizeFunction
    }
    // Keep the framework loaded for the lifetime of the function pointers.
    private static let symbols: Symbols? = {
        guard let handle = dlopen("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation", RTLD_NOW) else { return nil }
        guard let copy = dlsym(handle, "_CFPreferencesCopyValueWithContainer"),
              let set = dlsym(handle, "_CFPreferencesSetValueWithContainer"),
              let sync = dlsym(handle, "_CFPreferencesSynchronizeWithContainer") else {
            dlclose(handle)
            return nil
        }
        return Symbols(copy: unsafeBitCast(copy, to: CopyFunction.self),
                       set: unsafeBitCast(set, to: SetFunction.self),
                       synchronize: unsafeBitCast(sync, to: SynchronizeFunction.self))
    }()
    public static let symbolsAvailable = symbols != nil
    private let container: URL

    public init(homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser) {
        container = homeDirectory.appending(path: "Library/Group Containers/group.com.apple.controlcenter")
    }

    public func accessStatus() -> AccessStatus {
        guard Self.symbolsAvailable else { return .unsupported }
        do {
            _ = try FileManager.default.contentsOfDirectory(atPath: container.appending(path: "Library/Preferences").path)
            return .granted
        } catch {
            let error = error as NSError
            let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError
            if error.domain == NSCocoaErrorDomain && error.code == CocoaError.fileReadNoPermission.rawValue
                || underlying?.domain == NSPOSIXErrorDomain && [Int(EPERM), Int(EACCES)].contains(underlying?.code ?? 0) {
                return .denied
            }
            if error.domain == NSCocoaErrorDomain && error.code == CocoaError.fileReadNoSuchFile.rawValue
                || underlying?.domain == NSPOSIXErrorDomain && underlying?.code == Int(ENOENT) {
                return .unsupported
            }
            return .denied
        }
    }

    private func checkedSymbols() throws(BackendError) -> Symbols {
        switch accessStatus() {
        case .denied: throw .permissionDenied
        case .unsupported: throw .unsupported
        case .granted: break
        }
        guard let symbols = Self.symbols else { throw .unsupported }
        return symbols
    }

    public func readTrackedApplications() throws(BackendError) -> Data {
        let symbols = try checkedSymbols()
        guard let value = symbols.copy("trackedApplications" as CFString, "group.com.apple.controlcenter" as CFString,
                                       kCFPreferencesCurrentUser, kCFPreferencesAnyHost, container.path as CFString)?.takeRetainedValue(),
              let data = value as? Data else { throw .missingValue }
        return data
    }

    public func writeTrackedApplications(_ data: Data) throws(BackendError) {
        let symbols = try checkedSymbols()
        symbols.set("trackedApplications" as CFString, data as CFData, "group.com.apple.controlcenter" as CFString,
                    kCFPreferencesCurrentUser, kCFPreferencesAnyHost, container.path as CFString)
        guard symbols.synchronize("group.com.apple.controlcenter" as CFString, kCFPreferencesCurrentUser,
                                  kCFPreferencesAnyHost, container.path as CFString).boolValue else { throw .synchronizeFailed }
    }
}
