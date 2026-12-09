# FocuBili-UI · 焦点哔哩（UI 重设计版）

<p align="center">
  <img src="assets/icon/focubili_icon.png" width="128" alt="FocuBili 图标">
</p>

<p align="center">
  在 FocuBili 之上重做界面与交互：更强的层次感、更顺的动效、更少的风控踩坑。
</p>

<p align="center">
  <a href="https://github.com/ningqi24/FocuBili-UI/releases/latest"><img src="https://img.shields.io/github/v/release/ningqi24/FocuBili-UI?display_name=tag&sort=semver" alt="GitHub Release"></a>
  <img src="https://img.shields.io/badge/Flutter-3.44.6-02569B?logo=flutter" alt="Flutter 3.44.6">
  <img src="https://img.shields.io/badge/Android-7.0+-3DDC84?logo=android" alt="Android 7.0+">
  <img src="https://img.shields.io/badge/Windows-10%201809+-0078D4?logo=windows" alt="Windows 10 1809+">
  <a href="https://qm.qq.com/q/szv665wx7W"><img src="https://img.shields.io/badge/QQ%E7%BE%A4-1055054828-12B7F5?logo=tencentqq&logoColor=white" alt="官方QQ群 1055054828"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue" alt="GPL-3.0"></a>
</p>

> [!IMPORTANT]
> 这是 [@ningqi24](https://github.com/ningqi24) 基于 [L1Xu4n/FocuBili](https://github.com/L1Xu4n/FocuBili) 的 **UI 重设计 Fork**。产品功能、接口与隐私模型沿用上游，本仓库专注于界面、交互与本地化修复。下载和问题反馈请走本仓库的 Releases 与 Issues。

## 这个 Fork 和上游有什么不同

如果你已经在用上游 FocuBili，下面是本仓库实际改动的地方。

### 界面与视觉

| 项目 | 上游 | 本仓库 |
|---|---|---|
| 卡片层次 | 纯白 + 1px 描边 | 柔和投影，卡片从背景浮起 |
| 圆角 | 16px | 22px（面板 24px） |
| 文字层级 | 大量 w700/w800 | 正文 w600，仅计时数字与分享卡保留重字重 |
| 页面背景 | 纯色 | 极淡竖向渐变，有前后纵深 |
| 底栏 | 经典五格 | 悬浮玻璃 dock（可切回五格） |
| 主题色 | 6 种 | 13 种（合并上游鲜艳色与原有低饱和色） |

### 交互

| 项目 | 上游 | 本仓库 |
|---|---|---|
| 首页 ↔ 专注页 | 点击切换 | 上滑进入专注、下滑返回首页，带联动位移动画 |
| 设置页卡片 | 固定列表 | 分区可拖动、折叠、重命名，按钮可隐藏，支持跨组移动 |
| 学习清单多选 | 逐个点选 | 支持 Shift 连选区间 |

### 兼容与修复

| 项目 | 上游 | 本仓库 |
|---|---|---|
| Cookie 登录 | 需完整 Cookie 头 | 可直接粘贴 SESSDATA 值 |
| 412 风控提示 | 通用「接口不可用」 | 明确说明是风控，并引导修改 UA |
| 自定义 User-Agent | 仅部分接口生效 | 全部请求生效 |
| 缺字设备（如华为） | 标题可能整段空白 | 内置字体回退链，自动降级 |
| 启动白屏 | 初始化阻塞首帧 | 启动图立即显示 |

## 下载与安装

**[下载最新版 v1.9.1](https://github.com/ningqi24/FocuBili-UI/releases/latest)** · [v1.9.1 更新说明](docs/RELEASE_NOTES_v1.9.1.md) · [反馈问题](https://github.com/ningqi24/FocuBili-UI/issues)

| 平台 | 文件 | 说明 |
|---|---|---|
| Android 7.0+ | `FocuBili-v1.9.1-android.apk` | 包名 `com.focubili.ui`，可与上游共存 |
| Windows 10 1809+ | `FocuBili-v1.9.1-windows-x64-setup.exe` | 无商业签名，可能提示"未知发布者" |
| Windows 便携版 | `FocuBili-v1.9.1-windows-x64-portable.zip` | 完整解压后运行，保留同目录 DLL 与 `data/` |
| macOS | `FocuBili-v1.9.1-macos-universal.dmg` | ad-hoc 签名、未公证，见 [Apple 平台说明](docs/APPLE_PLATFORMS.md) |
| Ubuntu 24.04 / amd64 | `FocuBili-v1.9.1-linux-amd64.deb` | 见 [Linux 平台说明](docs/LINUX_PLATFORMS.md) |

> [!WARNING]
> **Android 包名已从 `com.focubili.app` 改为 `com.focubili.ui`**，好处是可以和上游版本装在同一台设备上。但从旧版本（v1.8.2 及更早）升级到 v1.9.1 时，系统会视为两个不同应用，**无法覆盖升级，旧数据也不会自动迁移**。升级前请先用「设置 → 数据导入与导出」保存设置和登录信息。详见 [应用标识说明](docs/APP_IDENTITY.md)。

## v1.9.1 更新摘要

- **界面质感**：卡片加柔和投影与大圆角，字重降档，页面背景加极淡渐变。
- **启动体验**：启动图立即显示，不再先白屏；停留时长 0.5 秒。
- **专注页手势**：首页上滑进入专注，专注页下滑返回首页。
- **设置页**：分区可重命名、折叠、跨组移动；主题色扩充到 13 种；底栏改名为「悬浮 dock 栏」。
- **修复**：Cookie 纯值登录、412 风控提示、华为设备缺字、UA 设置未全接口生效、清单 Shift 连选。

完整说明见 [v1.9.1 发布说明](docs/RELEASE_NOTES_v1.9.1.md)。

## 开始使用

首次打开后：

1. 首页点"开始搜索"，输入关键词、BV 号或视频链接。
2. 想继续学习的分 P 加入学习清单；需要专注时在首页或播放页开始计时。
3. 播放页可记录时间点笔记，之后从"我的 → 时间点笔记"查看。
4. 从"我的 → 设置"调整主题、播放器、布局与网络。

账号只读保护默认开启。登录后可读取收藏夹、关注和订阅的 UGC 合集；点赞、投币、收藏、关注等写操作需主动关闭只读保护。

### 焦点订阅

焦点订阅、系统通知、后台检查**默认均关闭**，需在"我的 → 焦点订阅"主动开启。它与 B 站账号的关注、收藏互相独立，不会修改账号数据，也不提供云端同步。

不同平台的后台检查能力不同：

| 平台 | 运行范围 |
|---|---|
| Android | WorkManager 每小时请求，实际时机由系统决定；省电与厂商策略可能延迟 |
| Windows / macOS / Linux | 应用运行期间有效，退出后停止 |
| iOS | 系统机会式安排，不保证每小时执行 |

详细机制见上游 [FocuBili README](https://github.com/L1Xu4n/FocuBili#readme)。

## 数据、隐私与诊断

- 无自建服务器；学习清单、笔记、专注记录、搜索和观看记录只存在本机。
- 手机号、密码和人机验证在 B 站官方网页完成，应用不收集 B 站密码。
- **登录信息导出文件含明文 Cookie，可用来登录你的账号，请勿分享或上传**。
- 遇到问题可在"问题诊断"查看构建号与脱敏状态，再到 [GitHub Issues](https://github.com/ningqi24/FocuBili-UI/issues) 或 [QQ群 1055054828](https://qm.qq.com/q/szv665wx7W) 反馈。

项目依赖非官方接口，网络、账号权限和平台风控都可能影响使用。不会绕过充电专属、会员、课堂、私密内容或其他访问控制。

## 本地构建与贡献

需要 Flutter 3.44.6、JDK 21、Android SDK 36、NDK 28.2.13676358；Windows 另需 Visual Studio 2022 C++ 桌面开发工具。

```bash
git clone https://github.com/ningqi24/FocuBili-UI.git
cd FocuBili-UI
git checkout v1.9.1
flutter pub get
flutter analyze
flutter test
dart tool/write_build_metadata.dart
flutter build apk --debug
```

调试 APK 使用 `.preview` 包名，与正式包数据不互通。提交前请阅读 [贡献指南](CONTRIBUTING.md)。

界面设计规范见 [docs/design/focubili-ui-redesign.html](docs/design/focubili-ui-redesign.html)。以往版本见 [全部 Releases](https://github.com/ningqi24/FocuBili-UI/releases)。

## 致谢

上游 [FocuBili](https://github.com/L1Xu4n/FocuBili) 提供完整的产品基础。技术上还参考了 [PiliPala](https://github.com/guozhigq/pilipala)、[PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus) 和 [JKVideo](https://github.com/tiajinsha/JKVideo)。详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 许可证

以 [GNU General Public License v3.0](LICENSE) 发布。使用、修改或分发时请同时遵守第三方许可证、平台条款与内容版权要求。

项目主要在 DeepSeek 协助下开发。

友情链接：[Astras.cc](https://astras.cc/) —— @ningqi24 的个人作品导航网站（可投稿作品收录）
