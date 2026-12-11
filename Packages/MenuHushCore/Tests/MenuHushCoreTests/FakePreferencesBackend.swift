import Foundation
import Synchronization
@testable import MenuHushCore

final class FakePreferencesBackend: PreferencesBackend {
    struct State {
        var data: Data
        var access: AccessStatus = .granted
        var writes = 0
        var replacementAfterWrite: Data?
        var writeError: BackendError?
    }
    let state: Mutex<State>
    init(data: Data) { state = Mutex(State(data: data)) }
    var writes: Int { state.withLock { $0.writes } }
    func accessStatus() -> AccessStatus { state.withLock { $0.access } }
    func readTrackedApplications() throws(BackendError) -> Data {
        switch accessStatus() {
        case .denied: throw .permissionDenied
        case .unsupported: throw .unsupported
        case .granted: return state.withLock { $0.data }
        }
    }
    func writeTrackedApplications(_ data: Data) throws(BackendError) {
        if let error = state.withLock({ $0.writeError }) { throw error }
        switch accessStatus() {
        case .denied: throw .permissionDenied
        case .unsupported: throw .unsupported
        case .granted: break
        }
        state.withLock {
            $0.writes += 1
            $0.data = $0.replacementAfterWrite ?? data
            $0.replacementAfterWrite = nil
        }
    }
}
