import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel?
    private var statusItem: StatusItemController?
    private var popover: ManagerPopoverController?
    private var introTask: Task<Void, Never>?
    private let settingsWindow = SettingsWindowController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let model = AppModel()
        self.model = model
        model.start()
        let openSettings = { [weak self] in
            self?.popover?.close()
            self?.settingsWindow.show(model: model)
        }
        let popover = ManagerPopoverController(model: model, openSettings: openSettings)
        self.popover = popover
        statusItem = StatusItemController(model: model, popover: popover, openSettings: openSettings)
        if model.access != .granted {
            settingsWindow.show(model: model)
        } else {
            introTask = Task { @MainActor [weak self] in
                guard Task.isCancelled == false else { return }
                self?.statusItem?.showManagerIntroIfNeeded()
            }
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        introTask?.cancel()
        introTask = nil
        popover?.close()
        model?.stop()
        return .terminateNow
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if let model { settingsWindow.show(model: model) }
        return false
    }
}
