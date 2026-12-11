import AppKit
import SwiftUI

final class SettingsWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private weak var model: AppModel?

    func show(model: AppModel) {
        self.model = model
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsRootView().environment(model)))
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.title = "MenuHush 设置"
            window.delegate = self
            window.setContentSize(NSSize(width: 480, height: 420))
            window.contentMinSize = NSSize(width: 420, height: 320)
            window.isReleasedWhenClosed = false
            window.setFrameAutosaveName("MenuHushSettingsV2")
            if window.setFrameUsingName("MenuHushSettingsV2") == false { window.center() }
            self.window = window
        }
        model.setSettingsVisible(true)
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        model?.setSettingsVisible(false)
    }

    func windowDidMiniaturize(_ notification: Notification) {
        model?.setSettingsVisible(false)
    }

    func windowDidDeminiaturize(_ notification: Notification) {
        model?.setSettingsVisible(true)
    }
}
