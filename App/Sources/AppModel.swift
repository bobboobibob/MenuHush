import AppKit
import Observation
import MenuHushCore

struct AppRow: Identifiable, Equatable {
    let id: String
    let name: String
    let section: MenuSection
    let isAllowed: Bool
    let presence: PresenceMatch?
    let detail: String?
    let isProtected: Bool
}

@MainActor @Observable
final class AppModel: RevealActions {
    @ObservationIgnored private let backend: any PreferencesBackend
    @ObservationIgnored private let store: TrackedApplicationsStore
    @ObservationIgnored private let protectedIDs: Set<String>
    @ObservationIgnored private let layoutStore: LayoutStore
    @ObservationIgnored private let backup: BackupService
    @ObservationIgnored private let catalog = AppCatalog()
    @ObservationIgnored private let loginItem = LoginItemController()
    @ObservationIgnored private var updatingLoginItem = false
    @ObservationIgnored private var lastDocument: TrackedApplicationsDocument?
    @ObservationIgnored private var lastRunning: Set<RunningProcess> = []
    @ObservationIgnored private var lastRowsLayout: Layout?
    @ObservationIgnored private var trackedAppsByID: [String: TrackedApp] = [:]
    @ObservationIgnored private var runningBundleURLs: [String: URL] = [:]
    @ObservationIgnored private var workspaceTasks: [Task<Void, Never>] = []
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var presenceDebounceTask: Task<Void, Never>?
    @ObservationIgnored private var pollMode: PollMode?
    @ObservationIgnored private var isRunning = false
    @ObservationIgnored private var isPanelVisible = false
    @ObservationIgnored private var isSettingsVisible = false
    @ObservationIgnored private var presenceDirty = true
    @ObservationIgnored private var bootstrapped = false

    private enum PollMode {
        case permission, active, background

        var interval: Duration {
            switch self {
            case .permission: .milliseconds(1500)
            case .active: .seconds(3)
            case .background: .seconds(15)
            }
        }
    }

    var launchAtLogin = false {
        didSet {
            guard !updatingLoginItem, launchAtLogin != oldValue else { return }
            do {
                try loginItem.setEnabled(launchAtLogin)
                setSettingsError(nil)
            } catch { setSettingsError("更新登录项失败：\(error.localizedDescription)") }
            refreshLoginItemStatus()
        }
    }
    private(set) var loginItemRequiresApproval = false
    private(set) var backupExists = false
    var backupURL: URL { backup.originalBackupURL }

    private(set) var access: AccessStatus = .denied
    private(set) var visibleRows: [AppRow] = []
    private(set) var hiddenRows: [AppRow] = []
    private(set) var alwaysHiddenRows: [AppRow] = []
    private(set) var absentRows: [AppRow] = []
    var presentRows: [AppRow] { visibleRows + hiddenRows + alwaysHiddenRows }
    var errorMessage: String?
    var settingsErrorMessage: String?
    var revealDuration: RevealDuration = .seconds10 {
        didSet {
            guard oldValue != revealDuration else { return }
            layoutStore.revealDuration = revealDuration
            reveal.updateDuration(revealDuration.duration)
        }
    }
    let reveal = RevealController()

    init(backend: any PreferencesBackend = ControlCenterPreferencesBackend(),
         defaults: UserDefaults = .standard,
         backupDirectory: URL = URL.applicationSupportDirectory.appending(path: "MenuHush")) {
        self.backend = backend
        protectedIDs = [Bundle.main.bundleIdentifier ?? "com.alcolife.menuhush"]
        store = TrackedApplicationsStore(backend: backend, protectedBundleIDs: protectedIDs)
        layoutStore = LayoutStore(defaults: defaults)
        backup = BackupService(directory: backupDirectory)
    }

    deinit {
        refreshTask?.cancel()
        presenceDebounceTask?.cancel()
        workspaceTasks.forEach { $0.cancel() }
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        reveal.attach(self)
        revealDuration = layoutStore.revealDuration
        synchronize(showRows: isPanelVisible)
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            let notifications = NSWorkspace.shared.notificationCenter.notifications(named: name)
            workspaceTasks.append(Task { [weak self] in
                for await _ in notifications {
                    guard !Task.isCancelled, let self else { return }
                    self.workspaceChanged()
                }
            })
        }
        let activations = NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification)
        workspaceTasks.append(Task { [weak self] in
            for await _ in activations {
                guard !Task.isCancelled, let self else { return }
                if self.isSettingsVisible { self.refreshSettings() }
            }
        })
        updatePolling()
    }

    func stop() {
        isRunning = false
        refreshTask?.cancel()
        refreshTask = nil
        pollMode = nil
        presenceDebounceTask?.cancel()
        presenceDebounceTask = nil
        workspaceTasks.forEach { $0.cancel() }
        workspaceTasks.removeAll()
        reveal.concealNow()
        // Retry a previous failed conceal before quitting; retain the marker on failure.
        if layoutStore.revealInProgress {
            do { try performConceal() } catch { report(error) }
        }
    }

    func setPanelVisible(_ visible: Bool) {
        guard isPanelVisible != visible else { return }
        isPanelVisible = visible
        presenceDebounceTask?.cancel()
        presenceDebounceTask = nil
        if visible { refresh() }
        updatePolling()
    }

    func setSettingsVisible(_ visible: Bool) {
        isSettingsVisible = visible
        if visible {
            refreshSettings()
            checkAccessOnly()
        }
        updatePolling()
    }

    private func updatePolling(revealing: Bool? = nil) {
        guard isRunning else { return }
        let mode: PollMode
        if isSettingsVisible && access != .granted { mode = .permission }
        else if isPanelVisible || (revealing ?? (reveal.state != .concealed)) { mode = .active }
        else { mode = .background }
        guard mode != pollMode else { return }
        pollMode = mode
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: mode.interval) } catch { return }
                guard !Task.isCancelled, let self else { return }
                switch mode {
                case .permission: self.checkAccessOnly()
                case .active: self.synchronize(showRows: self.isPanelVisible)
                case .background: self.synchronize(showRows: false)
                }
            }
        }
    }

    private func workspaceChanged() {
        presenceDirty = true
        guard isPanelVisible else { return }
        presenceDebounceTask?.cancel()
        presenceDebounceTask = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
            guard !Task.isCancelled, let self, self.isPanelVisible, self.presenceDirty,
                  let document = self.lastDocument else { return }
            self.rebuildRows(document)
        }
    }

    private func checkAccessOnly() {
        updateAccess(backend.accessStatus())
        if access == .granted && !bootstrapped { bootstrap(showRows: isPanelVisible) }
    }

    private func updateAccess(_ next: AccessStatus) {
        guard access != next else { return }
        access = next
        if next != .granted {
            // A revoked permission cannot be used to conceal. Keep the on-disk recovery marker.
            reveal.resetWithoutConceal()
            bootstrapped = false
            lastDocument = nil
            trackedAppsByID = [:]
            presenceDirty = true
            if !visibleRows.isEmpty { visibleRows = [] }
            if !hiddenRows.isEmpty { hiddenRows = [] }
            if !alwaysHiddenRows.isEmpty { alwaysHiddenRows = [] }
            if !absentRows.isEmpty { absentRows = [] }
        }
        updatePolling()
    }

    private func bootstrap(showRows: Bool) {
        do {
            let initial = try store.load()
            try backup.saveOriginalIfNeeded(initial.encoded())
            if !backupExists { backupExists = true }
            let document = try reconcile(initial, mode: layoutStore.revealInProgress ? .enforceLayout : .adoptSystem)
            layoutStore.revealInProgress = false
            bootstrapped = true
            setSystemError(nil)
            accept(document, showRows: showRows)
        } catch { report(error) }
    }

    func refresh() {
        synchronize(showRows: true)
    }

    private func synchronize(showRows: Bool) {
        updateAccess(backend.accessStatus())
        guard access == .granted else { return }
        guard bootstrapped else { bootstrap(showRows: showRows); return }
        do {
            var document = try store.load()
            if reveal.state == .concealed {
                let recovering = layoutStore.revealInProgress
                document = try reconcile(document, mode: recovering ? .enforceLayout : .adoptSystem)
                layoutStore.revealInProgress = false
            }
            setSystemError(nil)
            accept(document, showRows: showRows)
        } catch { report(error) }
    }

    private func reconcile(_ document: TrackedApplicationsDocument, mode: ReconcileMode) throws -> TrackedApplicationsDocument {
        let result = Reconciler.reconcile(layout: layoutStore.layout, apps: document.apps, protected: protectedIDs, mode: mode)
        let updated = result.allow.isEmpty && result.deny.isEmpty
            ? document : try store.apply(allow: result.allow, deny: result.deny)
        layoutStore.layout = result.layout
        return updated
    }

    func handleTileTap(for bundleID: String, optionHeld: Bool) {
        guard let app = trackedAppsByID[bundleID] else { return }
        let section = layoutStore.layout.section(for: bundleID) ?? (app.isAllowed ? .visible : .hidden)
        setSection(TileInteractionPlanner.tapTarget(from: section, optionHeld: optionHeld), for: bundleID)
    }

    func toggleVisibility(for bundleID: String) {
        handleTileTap(for: bundleID, optionHeld: false)
    }

    func setSection(_ section: MenuSection, for bundleID: String) {
        guard !protectedIDs.contains(bundleID), bootstrapped, access == .granted else { return }
        var layout = layoutStore.layout
        layout.sections[bundleID] = section
        let allowed: Bool
        switch section {
        case .visible: allowed = true
        case .hidden: allowed = reveal.state != .concealed
        case .alwaysHidden: allowed = reveal.state == .revealed(includeAlwaysHidden: true)
        }
        do {
            let document = try store.apply(allow: allowed ? [bundleID] : [], deny: allowed ? [] : [bundleID])
            layoutStore.layout = layout
            setSystemError(nil)
            accept(document, showRows: true)
        } catch { report(error) }
    }

    func performReveal(includeAlwaysHidden: Bool) throws {
        do {
            let document = try store.load()
            let targets = Reconciler.revealTargets(layout: layoutStore.layout, apps: document.apps, includeAlwaysHidden: includeAlwaysHidden)
            layoutStore.revealInProgress = true
            let updated = try store.apply(allow: targets, deny: [])
            setSystemError(nil)
            accept(updated, showRows: isPanelVisible)
            updatePolling(revealing: true)
        } catch { report(error); throw error }
    }

    func performConceal() throws {
        defer { updatePolling(revealing: false) }
        do {
            let document = try store.load()
            let targets = Reconciler.concealTargets(layout: layoutStore.layout, apps: document.apps, protected: protectedIDs)
            let updated = try store.apply(allow: [], deny: targets)
            layoutStore.revealInProgress = false
            setSystemError(nil)
            accept(updated, showRows: isPanelVisible)
        } catch { report(error); throw error }
    }

    func toggleReveal() {
        guard access == .granted, bootstrapped else { return }
        reveal.toggle(duration: revealDuration.duration)
    }

    func toggleRevealAll() {
        guard access == .granted, bootstrapped else { return }
        reveal.toggleRevealAll(duration: revealDuration.duration)
    }

    func revealAll() {
        guard access == .granted, bootstrapped else { return }
        reveal.revealAll(duration: revealDuration.duration)
    }

    func refreshLoginItemStatus() {
        let registration = loginItem.registration
        updatingLoginItem = true
        if launchAtLogin != registration.isEnabled { launchAtLogin = registration.isEnabled }
        if loginItemRequiresApproval != registration.requiresApproval { loginItemRequiresApproval = registration.requiresApproval }
        updatingLoginItem = false
    }

    private func refreshSettings() {
        refreshLoginItemStatus()
        let exists = FileManager.default.fileExists(atPath: backupURL.path)
        if backupExists != exists { backupExists = exists }
    }

    func openLoginItemsSettings() { loginItem.openLoginItemsSettings() }
    func icon(for bundleID: String) -> NSImage {
        guard let app = trackedAppsByID[bundleID] else { return catalog.cachedIcon(for: bundleID) }
        return catalog.icon(for: app, runningByBundle: runningBundleURLs)
    }

    func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"),
           NSWorkspace.shared.open(url) { return }
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
    }

    func allowAllAndClearLayout() {
        do {
            let current = try store.load()
            let updated = try store.apply(allow: Set(current.apps.map(\.id)), deny: [])
            layoutStore.layout = Layout()
            finishRestore(updated)
        } catch { setSettingsError("清空分组失败：\(error.localizedDescription)") }
    }

    func restoreOriginalBackup() {
        do {
            guard let data = try backup.loadOriginal() else {
                if backupExists { backupExists = false }
                setSettingsError("首次备份不存在，无法还原")
                return
            }
            let restored = try store.restore(from: data)
            let result = Reconciler.reconcile(layout: layoutStore.layout, apps: restored.apps,
                                              protected: protectedIDs, mode: .adoptSystem)
            layoutStore.layout = result.layout
            finishRestore(restored)
        } catch { setSettingsError("还原首次备份失败：\(error.localizedDescription)") }
    }

    private func finishRestore(_ document: TrackedApplicationsDocument) {
        // The restore and reset run synchronously on MainActor; a failed restore keeps its timer.
        reveal.resetWithoutConceal()
        layoutStore.revealInProgress = false
        updatePolling()
        setSystemError(nil)
        setSettingsError(nil)
        accept(document, showRows: isPanelVisible)
    }

    private func accept(_ document: TrackedApplicationsDocument, showRows: Bool) {
        if document != lastDocument {
            let apps = Dictionary(uniqueKeysWithValues: document.apps.map { ($0.id, $0) })
            for (id, old) in trackedAppsByID where apps[id]?.itemOwners != old.itemOwners {
                catalog.invalidateMetadata(for: id)
            }
            lastDocument = document
            trackedAppsByID = apps
            presenceDirty = true
        }
        if showRows { rebuildRows(document) }
    }

    private func rebuildRows(_ document: TrackedApplicationsDocument) {
        let running = Set(catalog.runningProcesses())
        let layout = layoutStore.layout
        guard presenceDirty || lastRunning != running || lastRowsLayout != layout else { return }
        presenceDirty = false
        lastRunning = running
        lastRowsLayout = layout
        runningBundleURLs = [:]
        for process in running {
            if let id = process.bundleID, let url = process.bundleURL {
                if runningBundleURLs[id] == nil || !url.path.contains(".app/Contents/") { runningBundleURLs[id] = url }
            }
        }
        let presence = PresenceResolver.resolve(apps: document.apps, running: Array(running))
        var groups: [MenuSection: [AppRow]] = [:]
        var absent: [AppRow] = []
        let rows = document.apps.filter { !protectedIDs.contains($0.id) }.map { app in
            AppRow(id: app.id, name: catalog.info(for: app, runningByBundle: runningBundleURLs).name,
                   section: layout.section(for: app.id) ?? (app.isAllowed ? .visible : .hidden),
                   isAllowed: app.isAllowed, presence: presence[app.id],
                   detail: presence[app.id] == .helper ? "后台托盘助手" : nil,
                   isProtected: protectedIDs.contains(app.id))
        }.sorted {
            let order = $0.name.localizedStandardCompare($1.name)
            return order == .orderedSame ? $0.id < $1.id : order == .orderedAscending
        }
        for row in rows {
            if row.presence == nil { absent.append(row) }
            else { groups[row.section, default: []].append(row) }
        }
        let visible = groups[.visible] ?? []
        let hidden = groups[.hidden] ?? []
        let alwaysHidden = groups[.alwaysHidden] ?? []
        if visibleRows != visible { visibleRows = visible }
        if hiddenRows != hidden { hiddenRows = hidden }
        if alwaysHiddenRows != alwaysHidden { alwaysHiddenRows = alwaysHidden }
        if absentRows != absent { absentRows = absent }
    }

    private func setSystemError(_ message: String?) {
        if errorMessage != message { errorMessage = message }
    }

    private func setSettingsError(_ message: String?) {
        if settingsErrorMessage != message { settingsErrorMessage = message }
    }

    private func report(_ error: any Error) {
        guard let error = error as? StoreError else {
            setSystemError("备份或恢复失败：\(error.localizedDescription)")
            return
        }
        switch error {
        case .backend(.permissionDenied):
            updateAccess(.denied)
            setSystemError("需要完全磁盘访问权限")
        case .backend(.unsupported):
            updateAccess(.unsupported)
            setSystemError("当前系统版本不受支持")
        case .backend(.missingValue): setSystemError("未找到系统菜单栏数据，请稍后重试")
        case .backend(.synchronizeFailed): setSystemError("系统设置同步失败，请稍后重试")
        case .document: setSystemError("系统菜单栏数据格式已变化，已停止写入以保护设置")
        case .verificationFailed: setSystemError("写入后校验失败，请稍后重试")
        }
    }
}
