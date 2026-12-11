import Foundation
import Testing
@testable import MenuHushCore

@MainActor
struct RevealControllerTests {
    final class Actions: RevealActions {
        var reveals: [Bool] = []
        var conceals = 0
        var failReveal = false
        var failConceal = false
        func performReveal(includeAlwaysHidden: Bool) throws {
            if failReveal { throw BackendError.permissionDenied }
            reveals.append(includeAlwaysHidden)
        }
        func performConceal() throws {
            conceals += 1
            if failConceal { throw BackendError.synchronizeFailed }
        }
    }
    @Test func automaticConceal() async {
        let actions = Actions()
        let controller = RevealController(sleep: { _ in })
        controller.attach(actions)
        controller.toggle(duration: .seconds(10))
        #expect(controller.state == .revealed(includeAlwaysHidden: false))
        await controller.pendingConceal?.value
        #expect(controller.state == .concealed)
        #expect(actions.conceals == 1)
    }
    @Test func secondClickCancelsTimer() async {
        let actions = Actions()
        let controller = RevealController(sleep: { _ in try await Task.sleep(for: .seconds(3600)) })
        controller.attach(actions)
        controller.toggle(duration: .seconds(10))
        let pending = controller.pendingConceal
        controller.toggle(duration: .seconds(10))
        await pending?.value
        #expect(controller.state == .concealed)
        #expect(actions.conceals == 1)
    }
    @Test func untilClickedHasNoTimer() {
        let actions = Actions()
        let controller = RevealController()
        controller.attach(actions)
        controller.toggle(duration: nil)
        #expect(controller.pendingConceal == nil)
        #expect(controller.state == .revealed(includeAlwaysHidden: false))
    }
    @Test func revealsAllAndRestartsTimerSafely() async {
        let actions = Actions()
        let controller = RevealController(sleep: { _ in })
        controller.attach(actions)
        controller.toggle(duration: .seconds(10))
        let oldTimer = controller.pendingConceal
        controller.revealAll(duration: nil)
        await oldTimer?.value
        #expect(controller.state == .revealed(includeAlwaysHidden: true))
        #expect(actions.reveals == [false, true])
        #expect(actions.conceals == 0)
    }
    @Test func revealFailureStaysConcealed() {
        let actions = Actions()
        actions.failReveal = true
        let controller = RevealController()
        controller.attach(actions)
        controller.toggle(duration: nil)
        #expect(controller.state == .concealed)
        #expect(controller.lastError != nil)
    }
    @Test func concealFailureRecordsError() {
        let actions = Actions()
        actions.failConceal = true
        let controller = RevealController()
        controller.attach(actions)
        controller.toggle(duration: nil)
        controller.concealNow()
        #expect(controller.state == .concealed)
        #expect(controller.lastError != nil)
    }
    @Test func toggleRevealAllRevealsThenConceals() async {
        let actions = Actions()
        let controller = RevealController(sleep: { _ in try await Task.sleep(for: .seconds(3600)) })
        controller.attach(actions)
        controller.toggleRevealAll(duration: .seconds(10))
        #expect(controller.state == .revealed(includeAlwaysHidden: true))
        #expect(actions.reveals == [true])
        let pending = controller.pendingConceal
        controller.toggleRevealAll(duration: .seconds(10))
        await pending?.value
        #expect(controller.state == .concealed)
        #expect(actions.conceals == 1)
    }
    @Test func toggleRevealAllUpgradesPartialRevealToFullReveal() async {
        let actions = Actions()
        let controller = RevealController(sleep: { _ in try await Task.sleep(for: .seconds(3600)) })
        controller.attach(actions)
        controller.toggle(duration: .seconds(10))
        #expect(controller.state == .revealed(includeAlwaysHidden: false))
        let pending = controller.pendingConceal
        controller.toggleRevealAll(duration: .seconds(10))
        await pending?.value
        #expect(controller.state == .revealed(includeAlwaysHidden: true))
        #expect(actions.reveals == [false, true])
        #expect(actions.conceals == 0)
        controller.toggleRevealAll(duration: nil)
        #expect(controller.state == .concealed)
        #expect(actions.conceals == 1)
    }
    @Test func updateDurationReschedulesActiveTimer() async throws {
        let actions = Actions()
        let controller = RevealController(sleep: { _ in })
        controller.attach(actions)
        controller.updateDuration(.seconds(5))
        #expect(controller.pendingConceal == nil)
        controller.toggle(duration: .seconds(10))
        let oldTimer = try #require(controller.pendingConceal)
        controller.updateDuration(nil)
        await oldTimer.value
        #expect(oldTimer.isCancelled)
        #expect(controller.pendingConceal == nil)
        #expect(controller.state == .revealed(includeAlwaysHidden: false))
        controller.updateDuration(.seconds(5))
        await controller.pendingConceal?.value
        #expect(actions.conceals == 1)
    }
    @Test func resetWithoutConcealCancelsTimerWithoutCallingPerformConceal() async throws {
        let actions = Actions()
        let controller = RevealController(sleep: { _ in })
        controller.attach(actions)
        controller.toggle(duration: .seconds(5))
        let timer = try #require(controller.pendingConceal)
        controller.resetWithoutConceal()
        await timer.value
        #expect(timer.isCancelled)
        #expect(controller.pendingConceal == nil)
        #expect(controller.state == .concealed)
        #expect(controller.lastError == nil)
        #expect(actions.conceals == 0)
    }
    @Test func failedUpgradeKeepsPreviousTimer() async throws {
        let actions = Actions()
        let controller = RevealController(sleep: { _ in })
        controller.attach(actions)
        controller.toggle(duration: .seconds(5))
        let timer = try #require(controller.pendingConceal)
        actions.failReveal = true
        controller.toggleRevealAll(duration: nil)
        #expect(controller.lastError != nil)
        #expect(controller.state == .revealed(includeAlwaysHidden: false))
        await timer.value
        #expect(actions.conceals == 1)
    }
    @Test func concealIsIdempotent() {
        let actions = Actions()
        let controller = RevealController()
        controller.attach(actions)
        controller.concealNow()
        #expect(actions.conceals == 0)
    }
}
