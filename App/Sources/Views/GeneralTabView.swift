import SwiftUI
import MenuHushCore

struct GeneralTabView: View {
    @Environment(AppModel.self) private var model
    @State private var confirmAllowAll = false
    @State private var confirmRestore = false

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                Picker("临时显示时长", selection: $model.revealDuration) {
                    ForEach(RevealDuration.allCases) { duration in
                        Text(duration.title).tag(duration)
                    }
                }
                Toggle("登录时自动启动", isOn: $model.launchAtLogin)
                if model.loginItemRequiresApproval {
                    LabeledContent("等待系统批准") {
                        Button("打开登录项设置") { model.openLoginItemsSettings() }
                    }
                }
            }
            Section("恢复") {
                LabeledContent {
                    Button("重置分组", role: .destructive) { confirmAllowAll = true }
                        .confirmationDialog("全部允许显示并清空分组？", isPresented: $confirmAllowAll, titleVisibility: .visible) {
                            Button("全部允许显示并清空分组", role: .destructive) { model.allowAllAndClearLayout() }
                            Button("取消", role: .cancel) {}
                        } message: {
                            Text("所有应用都将允许显示，现有的隐藏和始终隐藏分组会被清空。首次备份仍会保留。")
                        }
                } label: {
                    Text("全部允许显示")
                    Text("清空隐藏和始终隐藏分组，保留首次备份")
                }
                LabeledContent {
                    Button("还原备份", role: .destructive) { confirmRestore = true }
                        .disabled(model.backupExists == false)
                        .confirmationDialog("还原到首次备份？", isPresented: $confirmRestore, titleVisibility: .visible) {
                            Button("还原到首次备份", role: .destructive) { model.restoreOriginalBackup() }
                            Button("取消", role: .cancel) {}
                        } message: {
                            Text("将覆盖当前菜单栏开关。备份之后新增的记录可能被移除，MenuHush 自身仍保持显示。")
                        }
                } label: {
                    Text("首次备份")
                    Text("用首次备份覆盖当前菜单栏开关")
                }
            }
            Section {
                LabeledContent("备份文件") {
                    Button("在访达中显示") {
                        NSWorkspace.shared.activateFileViewerSelecting([model.backupURL])
                    }
                    .disabled(model.backupExists == false)
                }
                Text((model.backupURL.path as NSString).abbreviatingWithTildeInPath)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
        .formStyle(.grouped)
    }
}
