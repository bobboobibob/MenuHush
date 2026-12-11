import AppKit
import Observation
import MenuHushCore

final class StatusItemController: NSObject {
    private let model: AppModel
    private let openSettings: () -> Void
    private let statusItem: NSStatusItem
    private let popover: ManagerPopoverController
    private var lastAccess: AccessStatus
    private var lastSymbol: String?

    init(model: AppModel, popover: ManagerPopoverController, openSettings: @escaping () -> Void) {
        self.model = model
        self.popover = popover
        lastAccess = model.access
        self.openSettings = openSettings
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(clicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.setAccessibilityLabel("MenuHush")
            button.setAccessibilityHelp("左键临时显示隐藏图标，右键打开图标面板")
            button.setAccessibilityCustomActions([
                NSAccessibilityCustomAction(name: "打开图标面板") { [weak self] in
                    guard let self, let button = self.statusItem.button else { return false }
                    self.popover.show(relativeTo: button)
                    return self.popover.isShown
                },
                NSAccessibilityCustomAction(name: "打开设置") { [weak self] in
                    guard let self else { return false }
                    self.openSettings()
                    return true
                }
            ])
        }
        observe()
    }

    func showManagerIntroIfNeeded() {
        guard model.access == .granted,
              UserDefaults.standard.bool(forKey: "menuhush.didShowManagerIntro") == false,
              let button = statusItem.button, button.window != nil else { return }
        if popover.isShown == false { popover.toggle(relativeTo: button) }
        if popover.isShown, model.access == .granted {
            UserDefaults.standard.set(true, forKey: "menuhush.didShowManagerIntro")
        }
    }

    private func observe() {
        let becameGranted = lastAccess != .granted && model.access == .granted
        lastAccess = model.access
        withObservationTracking {
            updateIcon()
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in self?.observe() }
        }
        if becameGranted { showManagerIntroIfNeeded() }
    }

    private func updateIcon() {
        let symbol: String
        let description: String
        if model.access != .granted {
            symbol = "exclamationmark.triangle"
            description = model.access == .unsupported ? "MenuHush：当前系统版本不受支持" : "MenuHush：需要完全磁盘访问权限"
        } else if let error = model.errorMessage {
            symbol = "exclamationmark.triangle"
            description = error
        } else if model.reveal.state != .concealed {
            symbol = "eye"
            description = model.reveal.state == .revealed(includeAlwaysHidden: true)
                ? "MenuHush：全部临时显示中" : "MenuHush：临时显示中"
        } else {
            symbol = "eye.slash"
            description = "MenuHush：已收起"
        }
        guard let button = statusItem.button else { return }
        if lastSymbol != symbol {
            lastSymbol = symbol
            button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            button.image?.isTemplate = true
        }
        if button.toolTip != description {
            button.toolTip = description
            button.setAccessibilityValue(description)
        }
    }

    @objc private func clicked(_ sender: Any?) {
        let event = NSApp.currentEvent
        let action = StatusItemActionPlanner.resolveClick(
            isSecondaryClick: event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true,
            isPopoverShown: popover.isShown, access: model.access, hasSystemError: model.errorMessage != nil
        )
        switch action {
        case .togglePopover:
            if let button = statusItem.button { popover.toggle(relativeTo: button) }
        case .closePopoverOnly:
            popover.close()
        case .openSettings:
            openSettings()
        case .openPopoverForError:
            if let button = statusItem.button { popover.show(relativeTo: button) }
        case .toggleReveal:
            model.toggleReveal()
        }
    }
}
