import Foundation

public enum AccessStatus: Equatable, Sendable { case granted, denied, unsupported }
public enum BackendError: Error, Equatable, Sendable {
    case unsupported, permissionDenied, missingValue, synchronizeFailed
}
public protocol PreferencesBackend: Sendable {
    func accessStatus() -> AccessStatus
    func readTrackedApplications() throws(BackendError) -> Data
    func writeTrackedApplications(_ data: Data) throws(BackendError)
}
