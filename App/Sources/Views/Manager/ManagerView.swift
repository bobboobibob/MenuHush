import SwiftUI
import MenuHushCore

struct ManagerView: View {
    let openSettings: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var namespace
    @State private var showAlwaysHidden = false
    @State private var showAbsent = false
    @State private var isDrawerTargeted = false
    @State private var activeDrag: ActiveDrag?

    private struct ActiveDrag: Equatable {
        let sessionID: DragSession.ID
        let bundleID: String?
        let sourceSection: MenuSection?
    }

    var body: some View {
        VStack(spacing: 0) {
            if model.access == .granted {
                header
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 12)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if model.access == .granted {
                        managerContent
                    } else {
                        unauthorizedContent
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, model.access == .granted ? 4 : 16)
                .padding(.bottom, activeDrag == nil ? 16 : 80)
            }
        }
        .frame(width: 376)
        .frame(maxHeight: 560)
        .dragContainer(for: String.self, itemID: \.self, in: namespace) { ids in ids }
        .onDragSessionUpdated(updateDragSession)
        .onDisappear {
            activeDrag = nil
            isDrawerTargeted = false
        }
        .onChange(of: model.access) { _, access in
            if access != .granted { activeDrag = nil }
        }
        .overlay(alignment: .bottom) {
            if let activeDrag, model.access == .granted {
                DragDropDockView(targets: TileInteractionPlanner.dockTargets(excluding: activeDrag.sourceSection),
                                 onDrop: handleDrop)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.22, extraBounce: 0), value: activeDrag != nil)
        .transaction { transaction in
            if reduceMotion { transaction.animation = nil; transaction.disablesAnimations = true }
        }
    }

    private var isRevealingAll: Bool { model.reveal.state == .revealed(includeAlwaysHidden: true) }
    private var isRevealingHidden: Bool { model.reveal.state != .concealed }

    private var unauthorizedContent: some View {
        let unsupported = model.access == .unsupported
        return VStack(alignment: .leading, spacing: 12) {
            Label(unsupported ? "当前系统版本不受支持" : "需要完全磁盘访问权限",
                  systemImage: unsupported ? "exclamationmark.triangle" : "lock.shield")
                .font(.headline)
            Text(unsupported ? "当前系统的菜单栏设置接口不可用。" : "在设置中为 MenuHush 授权，即可管理菜单栏图标。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Button("打开设置", action: openSettings).buttonStyle(.borderedProminent)
                Button("退出") { NSApp.terminate(nil) }.buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func updateDragSession(_ session: DragSession) {
        switch session.phase {
        case .initial, .active:
            guard model.access == .granted else { return }
            let id = session.draggedItemIDs(for: String.self).first
            if let activeDrag, activeDrag.sessionID == session.id, activeDrag.bundleID == id { return }
            let source = id.flatMap { id in
                model.presentRows.first { $0.id == id } ?? model.absentRows.first { $0.id == id }
            }
            activeDrag = ActiveDrag(sessionID: session.id, bundleID: id, sourceSection: source?.section)
        case .ended, .dataTransferCompleted:
            if activeDrag?.sessionID == session.id { activeDrag = nil }
        @unknown default:
            if activeDrag?.sessionID == session.id { activeDrag = nil }
        }
    }

    private func handleDrop(_ ids: [String], to target: MenuSection) {
        activeDrag = nil
        let knownIDs = Set((model.presentRows + model.absentRows).map(\.id))
        let validIDs = TileInteractionPlanner.validDraggedIDs(ids, knownIDs: knownIDs)
        guard validIDs.isEmpty == false else { return }
        withAnimation(reduceMotion ? nil : .snappy) {
            for id in validIDs { model.setSection(target, for: id) }
            if target == .alwaysHidden { showAlwaysHidden = true }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 8) {
                Text("菜单栏图标").font(.headline)
                Spacer()
                headerActions
            }
            Text("单击图标切换显示与隐藏，拖动可更换分组")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var headerActions: some View {
        HStack(spacing: 4) {
            revealToggleButton
                .padding(.trailing, 4)
            Button { openSettings() } label: {
                Image(systemName: "gearshape")
                    .frame(width: 16, height: 14)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("设置")
            .accessibilityInputLabels(["设置"])
            .help("设置")
            Divider().frame(height: 16)
            Button { NSApp.terminate(nil) } label: {
                Image(systemName: "power")
                    .frame(width: 16, height: 14)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("退出 MenuHush")
            .accessibilityInputLabels(["退出"])
            .help("退出 MenuHush")
        }
    }

    private var revealToggleButton: some View {
        let label = isRevealingAll ? "关闭临时显示" : "临时显示全部"
        return Button { model.toggleRevealAll() } label: {
            Image(systemName: isRevealingAll ? "eye.fill" : "eye")
                .frame(width: 16, height: 14)
        }
        .buttonStyle(.bordered)
        .tint(isRevealingAll ? Color.accentColor : nil)
        .accessibilityLabel(label)
        .accessibilityValue(isRevealingAll ? "已开启" : "已关闭")
        .accessibilityInputLabels([Text(label)])
        .help(label)
    }

    private var managerContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let message = model.errorMessage {
                ErrorBannerView(message: message) { model.errorMessage = nil }
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("菜单栏上（\(model.visibleRows.count)）").font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                }
                IconZoneView(section: .visible, rows: model.visibleRows, dimmed: false,
                             isDropEnabled: activeDrag?.sourceSection != .visible,
                             emptyText: "拖到这里以显示在菜单栏", namespace: namespace)
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("已隐藏（\(model.hiddenRows.count)）").font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    if isRevealingHidden {
                        Label("临时显示中", systemImage: "eye").font(.caption)
                        if !isRevealingAll {
                            Button("收回") { model.toggleReveal() }.buttonStyle(.borderless).font(.caption)
                        }
                    }
                }
                IconZoneView(section: .hidden, rows: model.hiddenRows, dimmed: false,
                             isDropEnabled: activeDrag?.sourceSection != .hidden,
                             emptyText: "拖到这里以隐藏", namespace: namespace)
            }
            VStack(alignment: .leading, spacing: 8) {
                CollapsibleSectionHeader(title: "始终隐藏（\(model.alwaysHiddenRows.count)）",
                                         isExpanded: showAlwaysHidden, badgeText: isRevealingAll ? "临时显示中" : nil,
                                         isTargeted: isDrawerTargeted) {
                    showAlwaysHidden.toggle()
                }
                .dropDestination(for: String.self, isEnabled: activeDrag?.sourceSection != .alwaysHidden) { ids, _ in
                    isDrawerTargeted = false
                    handleDrop(ids, to: .alwaysHidden)
                }
                .onDropSessionUpdated { session in
                    let targeted = activeDrag?.sourceSection != .alwaysHidden && (session.phase == .entering || session.phase == .active)
                    if isDrawerTargeted != targeted { isDrawerTargeted = targeted }
                }
                if showAlwaysHidden {
                    IconZoneView(section: .alwaysHidden, rows: model.alwaysHiddenRows, dimmed: false,
                                 isDropEnabled: activeDrag?.sourceSection != .alwaysHidden,
                                 emptyText: "拖到这里以始终隐藏", namespace: namespace)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                CollapsibleSectionHeader(title: "未运行（\(model.absentRows.count)）", isExpanded: showAbsent) {
                    showAbsent.toggle()
                }
                if showAbsent {
                    IconZoneView(section: nil, rows: model.absentRows, dimmed: true,
                                 isDropEnabled: false,
                                 emptyText: "没有未运行的应用", namespace: namespace)
                }
            }
        }
    }
}
