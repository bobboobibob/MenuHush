import Foundation

public enum StoreError: Error, Equatable, Sendable {
    case backend(BackendError), document(TrackedApplicationsError), verificationFailed
}

public struct TrackedApplicationsStore: Sendable {
    private let backend: any PreferencesBackend
    private let protectedBundleIDs: Set<String>

    public init(backend: any PreferencesBackend, protectedBundleIDs: Set<String>) {
        self.backend = backend
        self.protectedBundleIDs = protectedBundleIDs
    }

    public func load() throws(StoreError) -> TrackedApplicationsDocument {
        let data: Data
        do { data = try backend.readTrackedApplications() }
        catch { throw .backend(error) }
        do { return try TrackedApplicationsDocument(data: data) }
        catch { throw .document(error) }
    }

    @discardableResult
    public func apply(allow: Set<String>, deny: Set<String>) throws(StoreError) -> TrackedApplicationsDocument {
        var document = try load()
        // Protection is an invariant of every write, including unrelated edits.
        let allowed = document.setAllowed(true, for: allow.union(protectedBundleIDs))
        let denied = document.setAllowed(false, for: deny.subtracting(protectedBundleIDs))
        guard allowed.isEmpty == false || denied.isEmpty == false else { return document }
        return try writeAndVerify(document)
    }

    @discardableResult
    public func ensureProtectedVisible() throws(StoreError) -> TrackedApplicationsDocument {
        try apply(allow: protectedBundleIDs, deny: [])
    }

    public func restore(from data: Data) throws(StoreError) -> TrackedApplicationsDocument {
        var document: TrackedApplicationsDocument
        do { document = try TrackedApplicationsDocument(data: data) }
        catch { throw .document(error) }
        _ = document.setAllowed(true, for: protectedBundleIDs)
        return try writeAndVerify(document)
    }

    private func writeAndVerify(_ document: TrackedApplicationsDocument) throws(StoreError) -> TrackedApplicationsDocument {
        let data: Data
        do { data = try document.encoded() }
        catch { throw .document(error) }
        do { try backend.writeTrackedApplications(data) }
        catch { throw .backend(error) }
        let actual = try load()
        guard actual == document else { throw .verificationFailed }
        return actual
    }
}
