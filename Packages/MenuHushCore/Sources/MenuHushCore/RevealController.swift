import Observation

@MainActor
public protocol RevealActions: AnyObject {
    func performReveal(includeAlwaysHidden: Bool) throws
    func performConceal() throws
}

@MainActor @Observable
public final class RevealController {
    public enum State: Equatable, Sendable { case concealed, revealed(includeAlwaysHidden: Bool) }
    public private(set) var state: State = .concealed
    public private(set) var lastError: String?
    @ObservationIgnored weak var actions: (any RevealActions)?
    @ObservationIgnored private let sleep: @Sendable (Duration) async throws -> Void
    @ObservationIgnored var pendingConceal: Task<Void, Never>?

    public init(sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) {
        self.sleep = sleep
    }
    deinit { pendingConceal?.cancel() }
    public func attach(_ actions: any RevealActions) { self.actions = actions }

    public func toggle(duration: Duration?) {
        if state == .concealed { beginReveal(includeAlwaysHidden: false, duration: duration) }
        else { concealNow() }
    }
    public func revealAll(duration: Duration?) { beginReveal(includeAlwaysHidden: true, duration: duration) }
    public func toggleRevealAll(duration: Duration?) {
        if state == .revealed(includeAlwaysHidden: true) { concealNow() }
        else { beginReveal(includeAlwaysHidden: true, duration: duration) }
    }

    private func beginReveal(includeAlwaysHidden: Bool, duration: Duration?) {
        guard let actions else { return }
        do {
            try actions.performReveal(includeAlwaysHidden: includeAlwaysHidden)
            state = .revealed(includeAlwaysHidden: includeAlwaysHidden)
            lastError = nil
            scheduleAutoConceal(duration: duration)
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func scheduleAutoConceal(duration: Duration?) {
        pendingConceal?.cancel()
        pendingConceal = nil
        guard let duration else { return }
        let sleep = sleep
        pendingConceal = Task { [weak self] in
            do {
                try await sleep(duration)
                try Task.checkCancellation()
            } catch { return }
            self?.concealNow()
        }
    }

    public func updateDuration(_ duration: Duration?) {
        guard state != .concealed else { return }
        scheduleAutoConceal(duration: duration)
    }

    public func resetWithoutConceal() {
        scheduleAutoConceal(duration: nil)
        state = .concealed
        lastError = nil
    }

    public func concealNow() {
        pendingConceal?.cancel()
        pendingConceal = nil
        guard state != .concealed else { return }
        do {
            try actions?.performConceal()
            lastError = nil
        } catch { lastError = error.localizedDescription }
        state = .concealed
    }
}
