<p align="center"><img src="App/Resources/Assets.xcassets/AppIcon.appiconset/icon_256x256.png" width="96" height="96" alt="MenuHush"></p>

# MenuHush

[简体中文](README.md) · [English](README.en.md)

把偶尔才用的菜单栏图标收起来，需要时单击唤回。MenuHush 直接使用 macOS 的应用级菜单栏开关，无需辅助功能或录屏权限。

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-444) ![Liquid Glass](https://img.shields.io/badge/UI-Liquid%20Glass-64849C) ![Swift 6](https://img.shields.io/badge/Swift-6-E65A32) [![GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-blue)](LICENSE) [![CI](https://github.com/bobboobibob/MenuHush/actions/workflows/ci.yml/badge.svg)](https://github.com/bobboobibob/MenuHush/actions/workflows/ci.yml)

![用系统应用演示菜单栏面板的四个区域，左为浅色，右为深色](docs/images/showcase.png)

<details>
<summary>查看通用设置与备份位置</summary>

![设置中的临时显示时长、登录启动、恢复和备份位置](docs/images/settings.png)

</details>

## 图标什么时候出现？

| 分组 | 平时 | 左键临时显示 | 面板内临时显示全部 |
| --- | --- | --- | --- |
| 菜单栏上 | 显示 | 显示 | 显示 |
| 已隐藏 | 隐藏 | 显示 | 显示 |
| 始终隐藏 | 隐藏 | 隐藏 | 显示 |

左键点菜单栏中的 MenuHush 可临时显示或收回图标。右键或按住 Control 点按可打开面板。面板中的眼睛按钮还能临时显示「始终隐藏」组。在设置中可选择 5、10、20、30 秒后自动收回，或直到再次点击。

- **点按图标**可在显示与隐藏间切换。从「始终隐藏」点按可移回菜单栏。按住 Option 点按可移入或移出「始终隐藏」。
- **拖动图标**可换组。底部快捷投放区提供显示或隐藏目标，也可直接拖到「始终隐藏」标题。
- **右键菜单或 VoiceOver 操作**可直接指定分组。「未运行」中的更改在应用下次运行时生效。齿轮角标表示匹配到后台助手。

## 安装

发布包适用于 Apple 芯片 Mac，最低部署版本为 macOS 26。本机在 macOS 27.2 上验证。系统还需提供兼容的控制中心偏好接口和数据格式。

1. 从 [GitHub Release](https://github.com/bobboobibob/MenuHush/releases/latest) 下载 DMG 或 ZIP，以及同一版本的 `SHA256SUMS.txt`。在下载目录运行 `shasum -a 256 MenuHush-v0.1.0-arm64.dmg`（ZIP 则替换扩展名），与清单中对应行核对。
2. 从磁盘映像或解压目录把 MenuHush 拖到「应用程序」。发行版采用 Ad-Hoc 签名，未经 Apple 公证。核对下载来源和校验和后，若系统因下载隔离阻止打开，可对本应用执行下方命令。
3. 在「系统设置 → 隐私与安全性 → 完全磁盘访问」中允许 MenuHush。覆盖更新后若提示未授权，将开关关闭再打开，或移除后重新添加 `/Applications/MenuHush.app`。

```sh
xattr -cr /Applications/MenuHush.app
open /Applications/MenuHush.app
```

从源码构建需要 Xcode 26.3 或更高版本与 XcodeGen。在仓库根目录运行 `./scripts/build.sh Release`，产物位于 `build/Build/Products/Release/MenuHush.app`。默认使用 Ad-Hoc 签名，本机开发签名配置见[贡献指南](CONTRIBUTING.md)。

## 数据与恢复

MenuHush 只修改控制中心偏好域 `group.com.apple.controlcenter` 中的 `trackedApplications`。普通分组更改只调整已识别记录的允许显示开关，写入前校验结构，写入后读回核对。应用通过本机进程和应用包匹配名称、图标与后台助手，不发送网络请求。

首次成功读取时，MenuHush 会在修改前将原始状态备份到 `~/Library/Application Support/MenuHush/trackedApplications.original.bplist`。设置中的「重置分组」会允许所有已识别的应用并清空分组。「还原备份」会整体恢复首次快照，可能移除后来新增的记录。两种操作都保留首次备份，并让 MenuHush 自身保持可见。

每个开关对应整个应用，同一应用的多个图标共享分组。运行状态来自进程匹配，进程在场时其图标可能暂未绘制。系统更新可能改变私有接口或格式，MenuHush 遇到缺失接口、权限不足或无法识别的结构时会停止相应操作。

[更新记录](CHANGELOG.md) · [安全与隐私](SECURITY.md) · [GPL-3.0-only 许可证](LICENSE)
