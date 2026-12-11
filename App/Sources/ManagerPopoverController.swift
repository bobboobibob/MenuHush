import AppKit
import SwiftUI

final class ManagerPopoverController: NSObject, NSPopoverDelegate {
    private let popover = NSPopover()
    private let model: AppModel
    private weak var statusButton: NSStatusBarButton?

    init(model: AppModel, openSettings: @escaping () -> Void) {
        self.model = model
        super.init()
        popover.delegate = self
        popover.behavior = .transient
        popover.animates = true
        let hosting = NSHostingController(rootView: ManagerView(openSettings: openSettings).environment(model))
        hosting.sizingOptions = .preferredContentSize
        popover.contentViewController = hosting
    }

    var isShown: Bool { popover.isShown }

    func toggle(relativeTo button: NSStatusBarButton) {
        if isShown { close(); return }
        show(relativeTo: button)
    }

    func show(relativeTo button: NSStatusBarButton) {
        guard !isShown, button.window != nil else { return }
        statusButton = button
        model.setPanelVisible(true)
        popover.animates = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion == false
        NSApp.activate()
        // Anchor to button.superview so swapping SF Symbols of different glyph heights
        // (e.g. eye.slash vs eye) on NSStatusBarButton does not shift the popover frame.
        let anchor = button.superview ?? button
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
        if !isShown { model.setPanelVisible(false) }
    }

    func popoverShouldClose(_ popover: NSPopover) -> Bool {
        // Let the button's mouse-up action handle this click before the transient popover dismisses.
        guard let event = NSApp.currentEvent, [.leftMouseDown, .rightMouseDown].contains(event.type),
              let button = statusButton, let window = button.window else { return true }
        let bounds = window.convertToScreen(button.convert(button.bounds, to: nil))
        return !bounds.contains(NSEvent.mouseLocation)
    }

    func popoverDidClose(_ notification: Notification) {
        model.setPanelVisible(false)
    }

    func close() {
        popover.animates = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion == false
        popover.close()
    }
}
