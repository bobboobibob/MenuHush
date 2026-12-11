import SwiftUI

struct PermissionView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if model.access == .unsupported {
                    Label("当前系统版本不受支持", systemImage: "exclamationmark.triangle")
                        .font(.title2)
                    Text("MenuHush 需要 macOS 26 或更高版本，并依赖系统菜单栏设置接口。当前接口或容器不可用，已停止读写。")
                } else {
                    Label("需要完全磁盘访问权限", systemImage: "lock.shield")
                        .font(.title2)
                    Text("1. macOS 将菜单栏开关保存在受保护的系统设置容器中，需要此权限才能管理图标。")
                    Text("2. 仅读写“系统设置 > 菜单栏”中“允许在菜单栏中显示”的开关数据，并在本机保存首次备份。")
                    Text("3. 不访问个人文档，不读取其他系统设置；不需要辅助功能或录屏权限。")
                    Button("打开系统设置") { model.openFullDiskAccessSettings() }
                        .buttonStyle(.borderedProminent)
                    Text("在列表中打开 MenuHush 的开关；如果不在列表里，点 + 选择 /Applications/MenuHush.app。")
                        .foregroundStyle(.secondary)
                    Text("授权后自动检查；如果系统要求重新打开 App，请退出后再次启动。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(32)
        }
    }
}
