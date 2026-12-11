import ServiceManagement

final class LoginItemController {
    var registration: (isEnabled: Bool, requiresApproval: Bool) {
        let status = SMAppService.mainApp.status
        return (status == .enabled || status == .requiresApproval, status == .requiresApproval)
    }
    func setEnabled(_ enabled: Bool) throws {
        if enabled { try SMAppService.mainApp.register() }
        else { try SMAppService.mainApp.unregister() }
    }
    func openLoginItemsSettings() { SMAppService.openSystemSettingsLoginItems() }
}
