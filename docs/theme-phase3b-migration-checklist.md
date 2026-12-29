# Phase 3b 业务迁移清单（裸 MaterialApp → appTestApp）

> 基线：`684a341`（Phase 3a 完成后的 dev HEAD）。这份清单只登记**尚未迁移**的裸 `MaterialApp(`，迁移一批就在这里勾掉。

## 口径

- 扫描 `test/**/*.dart`，排除 `test/widget_test.dart`、`test/splash_screen_test.dart`、`test/support/**`。
- 统计 `(?<![A-Za-z0-9_])MaterialApp\s*\(` 的出现次数；**未引用 `appTestApp`** 的文件才计入（已换 `appTestApp` 的文件不再上榜）。
- 基线：**88 个文件，188 处**（另有 5 个文件在 Phase 3a 及更早已用上 `appTestApp`）。
- 用法：`appTestApp(home: ...)`，来自 `test/support/app_test_harness.dart`；带 `textScaler` / 字体 `builder` 的用例用 `builder:` 参数接原 lambda，`ThemeData(fontFamily: ...)` 改为在 `builder` 里 `Theme.of(context).copyWith(textTheme: ...apply(...))`。

## 按 feature 分组（基线 88 文件 · 188 处；当前剩余见文末）

### profile — 29 文件 / 57 处（本批全部划掉）

- [x] `test/about_page_test.dart` (1)
- [x] `test/account_data_pages_test.dart` (1)
- [x] `test/android_permission_management_page_test.dart` (1)
- [x] `test/app_favorite_import_test.dart` (1)
- [x] `test/app_favorite_reorder_test.dart` (2)
- [x] `test/app_favorites_backup_ui_test.dart` (4)
- [x] `test/cache_management_custom_capacity_test.dart` (1)
- [x] `test/cache_management_page_test.dart` (1)
- [x] `test/double_tap_regions_test.dart` (2)
- [x] `test/favorite_folder_edit_dialog_test.dart` (1)
- [x] `test/following_groups_page_test.dart` (3)
- [x] `test/fullscreen_settings_preview_test.dart` (1)
- [x] `test/linux_platform_test.dart` (1)
- [x] `test/official_web_login_help_test.dart` (1)
- [x] `test/official_web_login_initialization_test.dart` (2)
- [x] `test/offline_cache_location_dialog_test.dart` (2)
- [x] `test/offline_course_section_test.dart` (2)
- [x] `test/offline_group_cards_test.dart` (1)
- [x] `test/offline_selection_test.dart` (1)
- [x] `test/offline_videos_page_test.dart` (3)
- [x] `test/personalization_settings_page_test.dart` (14)
- [x] `test/platform_services_test.dart` (2)
- [x] `test/problem_diagnostics_page_test.dart` (3)
- [x] `test/profile_collection_pages_test.dart` (1)
- [x] `test/review_pr26_regression_test.dart` (1)
- [x] `test/settings_search_section_test.dart` (1)
- [x] `test/update_ignore_ui_test.dart` (1)
- [x] `test/wbi_playback_test.dart` (1)
- [x] `test/windows_system_capabilities_page_test.dart` (1)

### shared — 11 文件 / 29 处（全部划掉）

- [x] `test/app_text_scale_test.dart` (2) — profile, search
- [x] `test/cache_review_probe_test.dart` (3) — common, profile
- [x] `test/player_control_size_test.dart` (1) — player, profile
- [x] `test/player_v18_visual_test.dart` (2) — notes, player
- [x] `test/refactor_r3_feedback_test.dart` (4) — player, profile
- [x] `test/refactor_ui_test.dart` (4→0) — player, profile：设置页与收藏夹两处已在 profile 批换 appTestApp，PlayerPage 两处随本批换完
- [x] `test/subscription_compact_ui_test.dart` (3) — player, subscriptions：因内嵌 `PlayerPage`（`playerBuilder`）提前随 player 批整体迁移，3 处全部换 `appTestApp`
- [~] `test/subscription_release_test.dart` (7→6) — focus, profile, subscriptions：渲染 `UserProfilePage` 的那处已换 `appTestApp`，其余 6 处留 subscriptions 批
- [x] `test/user_search_test.dart` (1) — profile, search
- [x] `test/v151_theme_and_surface_test.dart` (1) — player, profile
- [x] `test/watch_history_page_test.dart` (1) — common, profile

### player — 14 文件 / 29 处（本批全部划掉）

- [x] `test/clipboard_player_return_test.dart` (1)
- [x] `test/fullscreen_video_transform_test.dart` (1)
- [x] `test/mobile_video_transform_player_test.dart` (1)
- [x] `test/player_action_feedback_test.dart` (4)
- [x] `test/player_feedback_layout_test.dart` (5)
- [x] `test/player_note_flags_test.dart` (2)
- [x] `test/player_note_tile_layout_test.dart` (1)
- [x] `test/player_subtitle_caption_test.dart` (2)
- [x] `test/player_subtitle_export_test.dart` (1)
- [x] `test/player_tap_gesture_test.dart` (1)
- [x] `test/player_v18_gestures_test.dart` (6)
- [x] `test/review_pr24_regression_test.dart` (2)
- [x] `test/subtitle_request_provenance_test.dart` (1)
- [x] `test/subtitle_source_test.dart` (1)

### subscriptions — 5 文件 / 18 处（本批全部划掉）

- [x] `test/native_subscription_background_test.dart` (2)
- [x] `test/subscription_history_page_test.dart` (3)
- [x] `test/subscription_performance_probe_test.dart` (1)
- [x] `test/subscription_timeline_components_test.dart` (1)
- [x] `test/subscription_updates_page_test.dart` (11)

### focus — 11 文件 / 16 处（本批划掉 1 文件 / 1 处，剩余 10 文件 / 15 处）

- [ ] `test/course_cache_core_test.dart` (1)
- [ ] `test/focus_completion_dialog_test.dart` (1)
- [ ] `test/focus_interruption_dialog_test.dart` (1)
- [ ] `test/focus_reminder_background_guide_test.dart` (1)
- [ ] `test/focus_ruler_share_cards_test.dart` (1)
- [ ] `test/focus_share_card_test.dart` (2)
- [ ] `test/focus_statistics_page_test.dart` (3)
- [ ] `test/home_favorite_source_dialog_test.dart` (1)
- [x] `test/home_subscription_onboarding_backport_test.dart` (1) — 因测试内触发订阅引导玻璃确认弹窗，随 subscriptions 批提前迁移
- [ ] `test/player_focus_onboarding_test.dart` (2)
- [ ] `test/player_focus_sheet_test.dart` (2)

### common — 7 文件 / 12 处

- [ ] `test/adaptive_two_column_list_test.dart` (1)
- [ ] `test/core_ui_motion_test.dart` (2)
- [ ] `test/design_tokens_test.dart` (2)
- [ ] `test/drag_checkbox_selection_test.dart` (2)
- [ ] `test/editable_card_board_test.dart` (1)
- [ ] `test/flutter_video_frame_capture_test.dart` (3)
- [ ] `test/video_save_destination_dialog_test.dart` (1)

### notes — 3 文件 / 11 处

- [ ] `test/video_note_composer_layout_test.dart` (1)
- [ ] `test/video_note_detail_frames_test.dart` (1)
- [ ] `test/video_notes_page_test.dart` (9)

### search — 4 文件 / 9 处

- [ ] `test/review_pr29_regression_test.dart` (1)
- [ ] `test/search_content_filter_test.dart` (5)
- [ ] `test/search_multi_part_fallback_test.dart` (2)
- [ ] `test/search_page_layout_test.dart` (1)

### onboarding — 2 文件 / 3 处

- [ ] `test/first_launch_gate_test.dart` (1)
- [x] `test/tablet_layout_preferences_test.dart` (2)

### classroom — 1 文件 / 2 处

- [ ] `test/course_page_test.dart` (2)

### learning — 1 文件 / 2 处

- [ ] `test/learning_add_sheet_test.dart` (2)

### subscriptions 批次（subscriptions commit）

- **测试壳迁移**：checklist subscriptions 组 5 文件 / 18 处（`native_subscription_background_test`、`subscription_history_page_test`、`subscription_performance_probe_test`、`subscription_timeline_components_test`、`subscription_updates_page_test`）全部换 `appTestApp`（不含已随 player 批提前迁移的 `subscription_compact_ui_test`）。`subscription_history_page_test` 第 3 处自定义主题壳补 `themeMode`，保证 dark 分支走 `darkTheme`。
- **额外同步迁移（因本批玻璃弹窗断言需要 token 壳）**：`subscription_release_test` 剩余 6 处裸壳、`home_subscription_onboarding_backport_test` 1 处裸壳（该文件属 focus 组，一并勾掉）。合计 checklist 剩余 **27 个文件 / 52 处**（focus 10 / 15、subscriptions 0 / 0、common 7 / 12、notes 3 / 11、search 4 / 9、onboarding 1 / 1、classroom 1 / 2、learning 1 / 2）。另：`tablet_layout_test.dart`（5 处，因该文件早已引用 `appTestApp` 不在 88 基线口径内）因内嵌首页订阅引导缺 token 在本次一并换成 `appTestApp`（MaterialApp 0 处）。
- **lib 令牌迁移**：`lib/features/subscriptions` 原 14 处 token 审计命中全部清零（6 个文件），新增 1 处 `token-allow`（历史导入定时器 100ms 回调偏移）。全库设计令牌审计从 504/90 变为 `490 处 / 84 文件`（非 486/85 的原因：checklist 的 33/71、5/18 是**测试壳裸 MaterialApp** 口径，而 504/90 是 `lib/` 设计令牌口径，两者不同；本批清零的 14 处来自 `lib/features/subscriptions` 的 7 个文件，扣除后在册文件数为 84→减少 4 个文件净余其他批次）。
- **弹窗**：确认/信息型弹窗改 `showAppGlassDialog` + `AppGlassAlertDialog`（开启焦点订阅确认、开启成功信息提示、删除订阅源确认、取消焦点订阅确认、省电与自启动说明共 5 处）；添加/编辑订阅源输入弹窗 `_AddSourceDialog` 保留不透明 `AlertDialog`；`dialogTheme` 未改，仍不透明。
- **列表与玻璃**：订阅 feed 列表项与时间线列表项不加任何玻璃/模糊组件，截图测试内含 `BackdropFilter` 在 `SubscriptionFeedTile` 内为 0 的断言。
- **域色预判**：`lib/features/subscriptions` 无金色/会员/价格色（唯一色值命中为未读圆点的 `Colors.transparent`，已改用 `context.tokens.colors.transparent`）；因此**不新建** `palettes/subscription.dart` 或 `palettes/membership.dart`。
- **新增 token**：仅语义透明度 `opacity.glowBorderBase(0.55)/glowBorderSpan(0.4)/glowShadowBase(0.08)/glowShadowSpan(0.17)`（订阅源新内容辉光描边/阴影脉冲）；动效 token 复用前置 commit 的 `motion.breatheSlow(1600ms)/shimmer(1800ms)/shimmerPause(850ms)/easeInOut/overlay`。未新建播放器以外的域色板。

## 组件盘点（684a341 基线，`lib/` 排除 `lib/theme/`、`lib/core/theme/`）

| 组件 | 处数 | 文件数 |
| --- | ---: | ---: |
| `AppBar(` | 45 | 41 |
| `Card(` | 65 | 31 |
| `showDialog` | 71 | 42 |
| `showAppGlassDialog` | 22 | 12 |
| `AlertDialog(` | 59 | 35 |
| `AppGlassAlertDialog(` | 17 | 11 |
| `SimpleDialog(` | 6 | 6 |
| `showModalBottomSheet` | 15 | 12 |
| `showGeneralDialog` | 1 | 1 |

profile 批次之后（comment-stripped 同口径，含 Phase 3a 已迁移的玻璃弹窗）：`showDialog` 71/42、`showAppGlassDialog` 22/12、`AlertDialog(` 59/35、`AppGlassAlertDialog(` 17/11、`SimpleDialog(` 6/6、`showModalBottomSheet` 15/12；`AppBar(` 45/41、`Card(` 65/31、`showGeneralDialog` 1/1 未变。

### Card 自带 `shape: RoundedRectangleBorder` 的 2 处

- `lib/features/notes/video_note_list_tile.dart:144` — `Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: ...))`，选中态边框来自 `colors.primary`。
- `lib/features/profile/favorite_folder_card.dart:45` — `Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)))`。

这两处换 `AppCard` 时须保留 `borderRadius` / `side` 语义（`AppCard` 默认 `radii.card` = 22，选中边框需另给 `borderRadius`/外包一层）。

profile 批次处理：`favorite_folder_card.dart` 保留 `Card` + `shape: RoundedRectangleBorder(borderRadius: context.tokens.radii.card)`（保持 `InkWell`/裁剪与既有测试；`Card` 主题圆角本就是 `radii.card`，视觉一致）；`video_note_list_tile.dart` 留 notes 批。

## 迁移状态（每次提交后更新）

- 样板 commit（设置页一班）：9 个文件 30 处从 88 清单中划掉，另 1 处 `test/tablet_layout_test.dart` 第 126 行（该文件 Phase 3a 已用 appTestApp，不在 88 清单内）。
  - 已划掉：`about_page_test`(1)、`app_text_scale_test`(2)、`personalization_settings_page_test`(14)、`refactor_r3_feedback_test`(4)、`refactor_ui_test`(4)、`settings_search_section_test`(1)、`tablet_layout_preferences_test`(2)、`update_ignore_ui_test`(1)、`wbi_playback_test`(1)。
  - `refactor_ui_test` 仍留 2 处（PlayerPage 的两处，属后续 player 批）；`tablet_layout_test` 仍留 5 处。
- 剩余：79 个文件 / 158 处。

### profile 批次（profile commit）

- 迁移 `lib/features/profile` 除 `player_control_size_page.dart` 外的全部审计命中；`player_control_size_page.dart`（24 处）留到 player 批（含播放器遮罩/控制栏域色）。
- 测试壳：profile 组 24 个文件 + shared 中 3 个文件（`cache_review_probe_test`、`watch_history_page_test`、`user_search_test`）划掉，另把 `subscription_release_test` 中会渲染 `UserProfilePage` 的 1 处换成 `appTestApp`（其余 6 处留 subscriptions 批），剩余 51 个文件 / 107 处。
- 新增/调整 token：`motion.snackBar`(3s)、`motion.snackBarShort`(2s)、`motion.feedbackHold`(1.2s)、`radii.xs`(6)；`colors.borderSubtleSoft` 恢复并补文档（仅分组容器外框/内部分隔线）；移除 `sizes.bodyLarge/labelMedium`（改 `textTheme.*`，避免字号双轨）；新增 `lib/theme/palettes/media.dart` 内容型媒体调色板（封面角标/占位/二维码/WebView 底色，跨 profile/common/player 复用，不随明暗变化）。
- `token-allow`：仅逻辑时长（WebView 撤下延迟 220ms、二维码/登录轮询 2s/5s、WebView 桥接超时 12s/3s、加载提示 25s、分组弹窗退出等待 300ms），共 8 处。
- 玻璃：简单确认型弹窗迁移为 `showAppGlassDialog` + `AppGlassAlertDialog`（移除收藏/删除收藏夹/清空缓存/移除观看记录/清空记录/离线缓存删除/账号切换/导入确认/下载任务删除/人机验证帮助/规则说明/数据迁移确认）；输入型与复杂弹窗（收藏夹编辑、离线缓存位置、内容屏蔽编辑、分组导入选择、数据迁移选择、标签选择、下载队列外的复杂弹窗）保留不透明 `AlertDialog`/`SimpleDialog`。
- AppBar 未切 `AppGlassScaffold`（`profile_page` 保持 `Scaffold + AppBar`，避免改变布局与既有 AppBar 断言）；账号摘要卡保持 `AppCardVariant.raised`。
- 剩余：51 个文件 / 107 处（shared 4 / 7、player 14 / 29、subscriptions 5 / 18、focus 11 / 16、common 7 / 12、notes 3 / 11、search 4 / 9、onboarding 1 / 1、classroom 1 / 2、learning 1 / 2）。

### player 批次（player commit）

- 迁移 `lib/features/player/` 全部 38 个文件（284 处）与随批的 `lib/features/profile/player_control_size_page.dart`（24 处），共 308 处命中清零。
- 新增 `lib/theme/palettes/player.dart`（`AppPlayerPalette`，内容型播放器调色板）：仅用于播放器画面叠加层、听视频深底、互动分支、章节/字幕预览与 A-B 重复浮层等播放器内容区域，不随明暗主题变化；跨媒体共享的角标/遮罩色复用 `AppMediaPalette`（`onMedia`、`scrim`、`badge`、`loadingScrim`、`placeholderBackground`）。
- 扩展 `lib/theme/tokens.dart`：`radii.micro(4)/controlSmall(8)/panelSmall(12)`、`sizes.playerMicro(9)/playerCaptionSmall(10)/playerCaption(11)/playerLabel(12)/playerLabelLarge(13)/playerBody(14)/playerTitle(16)/playerHeading(17)/playerDisplay(20)`、`motion.exitFast(80ms)/overlay(180ms)/controls(260ms)/panelQuick(280ms)/panel(320ms)/feedbackAnim(650ms)/chapterFill(900ms)/linear/easeOut/easeIn/easeOutCubic/easeInCubic`、`opacity.selection/selectionStrong/noteSelected/noteIdle/surfaceElevated/panel/scrollbar/chapterActive/chapterIdle`。
- `token-allow`：player 批原标注 27 处；经复核已将其中 12 处视觉停留/过渡改走 motion token / motionDuration，剩余 15 处 + profile 批 8 处共 23 处保留，subscriptions 批新增 1 处历史重试回调偏移后为 **24 处**（全部为逻辑时长，完整清单见上方附录）。
- 测试壳：player 组 14 个文件 29 处 + shared 的 `player_control_size_test`(1)、`player_v18_visual_test`(2)、`v151_theme_and_surface_test`(1) 全部换 `appTestApp`；`refactor_ui_test` PlayerPage 剩余 2 处换完（4→0）。`appTestApp` 新增向后兼容参数 `navigatorKey`/`theme`/`darkTheme`（`pumpAppTestWidget` 同步）。player 批后按 checklist 口径实际剩余 **34 个文件 / 74 处**（shared 1 / 3、player 0 / 0、subscriptions 5 / 18、focus 11 / 16、common 7 / 12、notes 3 / 11、search 4 / 9、onboarding 1 / 1、classroom 1 / 2、learning 1 / 2）；比“只迁 player 组 29 处”的 37 / 78 多迁了 shared 3 文件 4 处，另加 `refactor_ui_test` 2 处（该文件已引用 `appTestApp`，不计入剩余口径）。`subscription_compact_ui_test`（3 处，player/subscriptions）因其 `playerBuilder` 内嵌 `PlayerPage`、依赖 `AppSemanticTokens`，本批一并迁移（shared 组清零）。此外 `test/widget_test.dart`（checklist 口径排除）中大量裸 `MaterialApp` 内嵌 `PlayerPage` 导致缺 token 断言失败，已将其 111 处 `MaterialApp` 全部换成 `appTestApp`（3 处自定义 `ThemeData` 改为 `AppTheme.light().copyWith(...)` 以保留 token）；`windows_playback_brightness_safety_test` 的亮度覆盖层源码断言同步为 `AppPlayerPalette.canvasBlack` + `Color.lerp`。以上后的最终剩余：**33 个文件 / 71 处**（shared 0 / 0、player 0 / 0、subscriptions 5 / 18、focus 11 / 16、common 7 / 12、notes 3 / 11、search 4 / 9、onboarding 1 / 1、classroom 1 / 2、learning 1 / 2）。

### `token-allow` 附录（当前累计 24 处，全部为逻辑定时/超时/系统回调）

subscriptions 批期间：player 批残留的 35 处中 12 处视觉停留/过渡已在独立前置 commit 改走 motion token / motionDuration；本批订阅历史页新增 1 处定时任务到期后的 100ms 回调缓冲偏移（纯逻辑定时），2 处 WebView 撤下注释归位，故当前注释数与豁免命中数一致（共 24 处）。

| 位置 | 上下文摘要 | 理由 |
| --- | --- | --- |
| `lib/features/player/player_ab_repeat_coordinator.dart:363` | `Do not hammer it with retries or leave an indefinitely stale loop. _abRepeatSeekAckTimer ??= Timer( ` | 逻辑时长，跳转确认等待上限 |
| `lib/features/player/player_controls_coordinator.dart:17` | `_PlayerAbRepeatCoordinator { static const Duration _controlsAutoHideDelay = Duration( seconds: 5,  t` | 逻辑时长，控制栏自动隐藏延迟 |
| `lib/features/player/player_controls_coordinator.dart:512` | `unawaited(_refreshPlayerDeviceStatus()); _playerStatusTimer = Timer.periodic( const Duration(minutes` | 逻辑时长，状态栏时钟每分钟刷新 |
| `lib/features/player/player_focus_coordinator.dart:209` | `_focusSeekTransitionTimer?.cancel(); _focusSeekTransitionTimer = Timer( const Duration(milliseconds:` | 逻辑时长，快进期间勿扰保护窗口 |
| `lib/features/player/player_learning_coordinator.dart:6` | `mixin _PlayerLearningCoordinator on State<PlayerPage>, _PlayerPlaybackSession { static const Duratio` | 逻辑时长，观看进度保存间隔 |
| `lib/features/player/player_notes_workspace.dart:9` | `Duration get _notesPanelAnimationDuration => context.tokens.motion.panelQuick; static const Duration` | 逻辑时长，笔记自动保存防抖 |
| `lib/features/player/player_notes_workspace.dart:305` | `if (_playbackSnapshot.phase == PlaybackPhase.ready && difference <= 350) { await Future<void>.delaye` | 逻辑时长，等待播放器渲染目标帧 |
| `lib/features/player/player_notes_workspace.dart:310` | `} await Future<void>.delayed( const Duration(milliseconds: 50),  token-allow: 逻辑时长，等待播放器渲染目标帧 );` | 逻辑时长，等待播放器渲染目标帧 |
| `lib/features/player/player_overlay_coordinator.dart:12` | `static const String _subtitleOffValue = '__focubili_subtitle_off__'; static const Duration _danmakuN` | 逻辑时长，下一段弹幕预加载阈值 |
| `lib/features/player/player_overlay_coordinator.dart:58` | `_danmakuFrameController = AnimationController( vsync: vsync, duration: const Duration(hours: 1),  to` | 逻辑时长，弹幕帧时钟周期 |
| `lib/features/player/player_overlay_coordinator.dart:674` | `); const Duration cueLookback = Duration( seconds: 5,  token-allow: 逻辑时长，弹幕段回看窗口 );` | 逻辑时长，弹幕段回看窗口 |
| `lib/features/player/player_playback_session.dart:733` | `} const Duration driftTolerance = Duration( seconds: 1,  token-allow: 逻辑时长，进度偏差容限 );` | 逻辑时长，进度偏差容限 |
| `lib/features/player/player_playback_session.dart:738` | `return true; } return delta > const Duration(seconds: 3);  token-allow: 逻辑时长，提示去重窗口 }` | 逻辑时长，提示去重窗口 |
| `lib/features/player/player_sleep_timer_coordinator.dart:126` | `super.initState(); _refresh = Timer.periodic( const Duration(seconds: 1),  token-allow: 逻辑时长，睡眠倒计时刷新` | 逻辑时长，睡眠倒计时刷新间隔 |
| `lib/features/player/widgets/fullscreen_video_transform.dart:79` | `_tapCandidate = event.timeStamp - _firstDownAt! <= const Duration(milliseconds: 150) &&  token-allow` | 逻辑时长，多指点击判定窗口 |
| `lib/features/player/widgets/fullscreen_video_transform.dart:138` | `setState(() { const Duration doubleTapWindow = Duration( milliseconds: 300,  token-allow: 逻辑时长，双指点击判` | 逻辑时长，双指点击判定窗口 |
| `lib/features/profile/login_page.dart:154` | `await Future<void>.delayed( const Duration( milliseconds: 220,  token-allow: 原生 WebView 平台视图撤下等待 ),` | 原生 WebView 平台视图撤下等待 |
| `lib/features/profile/login_page.dart:501` | `}); _pollTimer = Timer.periodic( const Duration(seconds: 2),  token-allow: 逻辑时长，扫码状态轮询间隔由 B 站二维码有效期决` | 逻辑时长，扫码状态轮询间隔由 B 站二维码有效期决定。 |
| `lib/features/profile/official_web_login_page.dart:34` | `bool _captchaResourceFailed = false; bool _captchaHelpOpen = false; static const _bridgeTimeout = Du` | 桥接超时 |
| `lib/features/profile/official_web_login_page.dart:79` | `try { userAgent = await controller.platform.getUserAgent().timeout( const Duration(seconds: 3),  tok` | 逻辑超时，读取 WebView UA 的兜底等待。 |
| `lib/features/profile/official_web_login_page.dart:134` | `_loadingTimer?.cancel(); _loadingTimer = Timer( const Duration(seconds: 25),  token-allow: 逻辑超时，网页加载` | 逻辑超时，网页加载超过 25 秒提示重试与兼容切换。 |
| `lib/features/profile/official_web_login_page.dart:172` | `_loginTimer?.cancel(); _loginTimer = Timer.periodic( const Duration(seconds: 5),  token-allow: 逻辑时长，` | 逻辑时长，登录会话轮询间隔。 |
| `lib/features/profile/official_web_login_page.dart:276` | `await Future<void>.delayed( const Duration( milliseconds: 220,  token-allow: 原生 WebView 平台视图撤下等待 ),` | 原生 WebView 平台视图撤下等待 |
| `lib/features/subscriptions/subscription_history_page.dart:55` | `if (deadlines.isNotEmpty) { final Duration retryBuffer = Duration( milliseconds: 100,  token-allow: ` | 逻辑时长，任务到期后触发重试回调的缓冲偏移 |

## 技术债 / 已知问题

- **Apple builds CI（不阻塞 Phase 3b，Phase 5 收口前必须处理）**：`Apple builds` 工作流在基线 `60e917e` 已失败（macOS/quality 成功、iOS 失败或取消），在 profile 批提交 `96918ab` 上仍失败，属于 Phase 3b 之前已存在的基线问题。在 Phase 5 收口前需定位并修复 Apple 构建，不能把该红灯带入 Phase 5 验收。
- **设备走查替代（CI 渲染走查）**：profile 批的视觉走查通过 GitHub Actions 的 Flutter widget test 真实引擎渲染明/暗 PNG（`test/profile_theme_capture_test.dart`，`FocuBili CI` 的 `workflow_dispatch`（手动触发，位于全量测试之前），artifact `profile-theme-captures`）并人工逐张检查，辅以玻璃滚动比例、媒体角标对比度与布局溢出断言。它不等同于 Android 真机截图走查；手动 APK 安装走查仍可作为补充。
- **profile 走查结果（已完成）**：6 个场景明/暗 15 张图全部通过并人工复核（明/暗个人中心、玻璃弹窗 60% 滚动、用户主页资料头与投稿角标、320px/180% 字号、收藏夹角标与占位、扫码登录二维码、WebView 登录页）。走查发现并修复 3 个真实问题：用户主页 320px/180% 大字号三处溢出（统计行改用 FittedBox、资料头高度按字号缩放、投稿卡按内容撑高）、WebView 登录页 WebView 区域补白底（`AppMediaPalette.webViewBackground`）、捕获测试字体回退与 path_provider/回环服务器夹具。修复后 6/6 场景通过。
