# 应用标识变更：与上游共存

为了让 `FocuBili-UI` 能与上游 `L1Xu4n/FocuBili` 装在同一台设备上，
把**安装标识**从 `com.focubili.app` 改为 `com.focubili.ui`。

## 各平台新标识

| 平台 | 新标识 |
| --- | --- |
| Android release | `com.focubili.ui` |
| Android debug | `com.focubili.ui.preview`（仍带 `.preview` 后缀） |
| iOS bundle | `com.focubili.ui` |
| macOS bundle | `com.focubili.ui` |
| Windows MSIX identity | `com.focubili.ui` |
| Linux application id | `com.focubili.ui` |

## 没有改动的东西

以下三项**保持 `com.focubili.app`**，因为它们不参与安装判重：

- Android `namespace` 与 Kotlin 包路径 `com/focubili/app/`
- 所有 MethodChannel 名（`com.focubili.app/playback` 等）
- iOS 后台任务标识 `com.focubili.app.subscription.refresh`

改这些会牵连几十处原生代码和测试，且对共存毫无帮助。

## 对老用户的影响

**这是破坏性变更。** v1.8.2 及更早版本的 release 包使用 `com.focubili.app`，
新版本用 `com.focubili.ui`，Android / iOS 会把它们当作两个不同的 App：

- 无法覆盖升级，必须先卸载旧版
- 卸载会清除 App 数据（登录状态、离线缓存、笔记、学习清单、订阅设置）

如需保留数据，请在卸载前先导出（设置 → 数据迁移）。
