import Foundation
import Testing
@testable import MenuHushCore

struct TrackedApplicationsStoreTests {
    private func fixture(protected: Set<String> = []) throws -> (FakePreferencesBackend, TrackedApplicationsStore) {
        let backend = FakePreferencesBackend(data: try Fixtures.sampleData())
        return (backend, TrackedApplicationsStore(backend: backend, protectedBundleIDs: protected))
    }

    @Test func writesOnlyTargets() throws {
        let (backend, store) = try fixture()
        let original = try store.load()
        let result = try store.apply(allow: [Fixtures.beta], deny: [Fixtures.alpha])
        #expect(backend.writes == 1)
        #expect(result.apps.map(\.isAllowed) == [false, true, true])
        #expect(result.apps[2] == original.apps[2])
    }
    @Test func skipsNoChange() throws {
        let (backend, store) = try fixture()
        _ = try store.apply(allow: [Fixtures.alpha], deny: [Fixtures.beta])
        #expect(backend.writes == 0)
    }
    @Test func protectsDeniedID() throws {
        let (_, store) = try fixture(protected: [Fixtures.alpha, Fixtures.beta])
        let result = try store.apply(allow: [], deny: [Fixtures.alpha, Fixtures.beta])
        #expect(result.apps.allSatisfy { $0.isAllowed })
    }
    @Test func repairsProtectionDuringUnrelatedWrite() throws {
        let (_, store) = try fixture(protected: [Fixtures.beta])
        let result = try store.apply(allow: [], deny: [Fixtures.alpha])
        #expect(result.apps[1].isAllowed)
    }
    @Test func ensuresProtection() throws {
        let (_, store) = try fixture(protected: [Fixtures.beta])
        #expect(try store.ensureProtectedVisible().apps[1].isAllowed)
    }
    @Test func reportsDeniedPermission() throws {
        let (backend, store) = try fixture()
        backend.state.withLock { $0.access = .denied }
        #expect(throws: StoreError.backend(.permissionDenied)) { try store.apply(allow: [Fixtures.beta], deny: []) }
        #expect(backend.writes == 0)
    }
    @Test func detectsReadbackMismatch() throws {
        let (backend, store) = try fixture()
        backend.state.withLock { $0.replacementAfterWrite = $0.data }
        #expect(throws: StoreError.verificationFailed) { try store.apply(allow: [Fixtures.beta], deny: []) }
    }
    @Test func rejectsInvalidRestoreBeforeWrite() throws {
        let (backend, store) = try fixture()
        #expect(throws: StoreError.document(.notPropertyList)) { try store.restore(from: Data()) }
        #expect(backend.writes == 0)
    }
    @Test func restoreProtectsSelf() throws {
        let (backend, store) = try fixture(protected: [Fixtures.beta])
        let restored = try store.restore(from: Fixtures.sampleData())
        #expect(restored.apps[1].isAllowed)
        #expect(backend.writes == 1)
    }
    @Test func rejectsMalformedLiveData() throws {
        let (backend, store) = try fixture()
        backend.state.withLock { $0.data = Data() }
        #expect(throws: StoreError.document(.notPropertyList)) { try store.apply(allow: [], deny: [Fixtures.alpha]) }
        #expect(backend.writes == 0)
    }
    @Test func reportsSynchronizationFailure() throws {
        let (backend, store) = try fixture()
        backend.state.withLock { $0.writeError = .synchronizeFailed }
        #expect(throws: StoreError.backend(.synchronizeFailed)) { try store.apply(allow: [Fixtures.beta], deny: []) }
    }
}
