# Phase 3b 业务迁移清单（裸 MaterialApp → appTestApp）

> 基线：`684a341`（Phase 3a 完成后的 dev HEAD）。这份清单只登记**尚未迁移**的裸 `MaterialApp(`，迁移一批就在这里勾掉。

## 口径（统一口径，唯一现行口径）

- 扫描 `test/**/*.dart`，**仅排除** `test/support/**` 测试夹具支持文件；包含 `test/widget_test.dart`、`test/splash_screen_test.dart`。
- 统计 `(?<![A-Za-z0-9_])MaterialApp\s*\(` 的**全部剩余出现次数**，不因文件已引用 `appTestApp` 就整文件跳过（同一文件内混合使用的裸壳也计入）。
- **统一基线（`684a341` 重算）：93 个文件 / 321 处。** 此前旧口径为 88 文件 / 188 处（只统计整文件未引用 `appTestApp` 的裸壳，且排除 `widget_test` 与 `splash_screen_test`），已废止：188 + `widget_test` 112 + `splash_screen_test` 7 + 混合文件 `tablet_layout_test` 6 + `focus_dashboard_test` 3 + `learning_list_page_test` 5 = 321。此前批次记录里的旧数字只作历史留档；**现行一律以统一口径（93/321）为准**，各批次后的统一口径剩余数见「迁移状态 › 统一口径核对」。
- **两套独立口径，禁止互相加减**：本清单的裸 `MaterialApp` 测试壳统计是 **Phase 3b 收口软指标**（清零即 Phase 3b 完成）；`python3 tool/check_design_tokens.py`（Phase 5 接 `--strict`/`--check` 强制门禁）统计的 `lib/` 设计令牌审计是 **Phase 5 硬指标**。两者分别计数，不可用一个数去减另一个。
- **Phase 3b 收口条件（已达成）**：测试壳线 = checklist 剩余裸 `MaterialApp` 清零 —— **splash 批后 0 文件 / 0 处**（合并批 5/16 → search 1/7 → splash 0/0）；`lib/` 审计线 = 交给 Phase 5 收口（`check_design_tokens.py --strict` 清零；splash 批后 **146 处 / 47 文件**）。两条线独立验收；不要求 Phase 3b 清零 lib 审计，也不允许用 lib 数字相减推算 checklist 剩余。
- 用法：`appTestApp(home: ...)`，来自 `test/support/app_test_harness.dart`；带 `textScaler` / 字体 `builder` 的用例用 `builder:` 参数接原 lambda，`ThemeData(fontFamily: ...)` 改为在 `builder` 里 `Theme.of(context).copyWith(textTheme: ...apply(...))`。

## 按 feature 分组（统一基线 93 文件 · 321 处；当前剩余见文末）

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

### focus — 12 文件 / 19 处（统一口径补录 `focus_dashboard_test` 3 处；本批全部划掉）

- [x] `test/course_cache_core_test.dart` (1)
- [x] `test/focus_completion_dialog_test.dart` (1)
- [x] `test/focus_dashboard_test.dart` (3) — 统一口径补录：该文件另有其他用例已用 `appTestApp`，旧口径整文件跳过导致漏计
- [x] `test/focus_interruption_dialog_test.dart` (1)
- [x] `test/focus_reminder_background_guide_test.dart` (1)
- [x] `test/focus_ruler_share_cards_test.dart` (1)
- [x] `test/focus_share_card_test.dart` (2)
- [x] `test/focus_statistics_page_test.dart` (3)
- [x] `test/home_favorite_source_dialog_test.dart` (1)
- [x] `test/home_subscription_onboarding_backport_test.dart` (1) — 因测试内触发订阅引导玻璃确认弹窗，随 subscriptions 批提前迁移
- [x] `test/player_focus_onboarding_test.dart` (2)
- [x] `test/player_focus_sheet_test.dart` (2)

### common — 7 文件 / 12 处（本批全部划掉）

- [x] `test/adaptive_two_column_list_test.dart` (1)
- [x] `test/core_ui_motion_test.dart` (2)
- [x] `test/design_tokens_test.dart` (2)
- [x] `test/drag_checkbox_selection_test.dart` (2)
- [x] `test/editable_card_board_test.dart` (1)
- [x] `test/flutter_video_frame_capture_test.dart` (3)
- [x] `test/video_save_destination_dialog_test.dart` (1)

### notes — 3 文件 / 11 处（本批全部划掉）

- [x] `test/video_note_composer_layout_test.dart` (1)
- [x] `test/video_note_detail_frames_test.dart` (1)
- [x] `test/video_notes_page_test.dart` (9)

### search — 4 文件 / 9 处

- [x] `test/review_pr29_regression_test.dart` (1)
- [x] `test/search_content_filter_test.dart` (5)
- [x] `test/search_multi_part_fallback_test.dart` (2)
- [x] `test/search_page_layout_test.dart` (1)

### onboarding — 2 文件 / 3 处

- [x] `test/first_launch_gate_test.dart` (1)
- [x] `test/tablet_layout_preferences_test.dart` (2)

### classroom — 1 文件 / 2 处

- [x] `test/course_page_test.dart` (2)

### learning — 1 文件 / 2 处

- [x] `test/learning_add_sheet_test.dart` (2)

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

### focus 批次（focus commit）

- 先单独提交 `lib/theme/palettes/focus.dart`（`AppFocusPalette`）：专注分享海报画布（深蓝紫渐变、光斑、金色星标、图表蓝）、刻度尺分享卡（纸/墨/蓝/橙固定美术稿）、礼花 Canvas 粒子色板与透明度、画布内白色文字/线条层级与固定字号/圆角档。理由：这些是导出/分享的固定美术稿，不随明暗或 ColorScheme 变化；页面内运行/暂停状态色改用 `colors.success`/`colorScheme`，不建通用域色板。故 palette 单独成 commit，不混在结构迁移里。
- `lib/features/focus` 144 处基准命中清零（12 个文件）：分享海报/刻度尺卡迁到 `AppFocusPalette`；普通页面圆角/透明度/字号迁到 `context.tokens.radii`/`opacity`/`textTheme`；礼花曲线改为 `context.motionCurve(context.tokens.motion.easeIn)`，纸屑圆角迁到 `AppFocusPalette.confettiPieceRadius`。
- tokens 增量（均在 `lib/theme/tokens.dart`）：`motion.celebration`(3000ms)；`opacity.focusChartGrid(0.55)/focusChartFillTop(0.28)/focusChartFillBottom(0.02)/focusTrackMuted(0.3)`；订阅辉光 token 由通用名 `glow*` 重命名为 `subscriptionGlow*` 并写明仅订阅源轨道使用边界；业务文件零新增 token 定义。
- **玻璃**：确认/信息型弹窗迁 `showAppGlassDialog` + `AppGlassAlertDialog`（`focus_dashboard` 任务已创建、`focus_do_not_disturb` 2 处、`focus_interruption_dialog` 鼓励与通知/闹钟权限 4 处、`focus_reminder_background_guide`、`focus_statistics_page` 删除/清空 2 处、`player_focus_onboarding`，共 11 处）；`AppGlassAlertDialog` 增加可选 `icon` 保留原有打气/勿扰/提醒图标。输入/选择/预览类保留不透明：`custom_focus_duration_dialog`、`_InterruptionReasonDialog`、`_TerminationReasonDialog`、`home_collection_card` 的 `HomeFavoriteSourceDialog`、`player_focus_sheet` 底部面板、`focus_share_preview` 预览；`focus_completion_dialog` 全屏礼花庆祝弹窗保留既有不透明 `AlertDialog`。`dialogTheme` 未改，列表项零玻璃。
- **CI 渲染走查**：`test/focus_theme_capture_test.dart` 覆盖 6 个场景明/暗截图（专注首页、专注统计看板、清空历史玻璃确认弹窗、完成庆祝弹窗、分享海报、播放器专注面板），`workflow_dispatch` 的 focus 场景列表已加入清空历史确认弹窗条目。
- `token-allow`：本批新增 17 处（全为逻辑时长/业务约束：续时 5 分钟、预设 25/45 分钟、打断阈值与系统设置返回超时、日期范围与默认时间、专注 1 分钟~3 小时约束、1 秒时钟周期、分享卡 1 小时单位换算、合集/关注缓存 TTL）；原 24 + 17 = **41 处**，与审计豁免命中一致。
- 测试壳：focus 组 11 文件 18 处（含新口径补录的 `focus_dashboard_test` 3 处）全部换 `appTestApp`；`appTestApp` 新增可选 `locale`/`supportedLocales`/`localizationsDelegates` 参数（默认 null，不传时行为不变）。
- 回归测试：`test/glass_test.dart` 增加 360×720 + textScaler 2.5 + 长标题 + 多行按钮的 `AppGlassAlertDialog(scrollable: true)` 用例，断言无溢出且正文滚动区 ≤ 60% 屏高（覆盖 subscriptions 批走查发现并修复的溢出）。
- 订阅历史页 100ms `token-allow` 确认：`deadlines.first.difference(now) + retryBuffer` 是调度时钟偏移，避免 `Timer` 早于 deadline 毫秒级唤醒后空转；无任何视觉动画/刷新，注释已改为“纯调度时钟偏移（防定时器早于 deadline 几毫秒触发空转），无视觉动画”。
- 统一口径核对（focus commit 后）：剩余 **19 文件 / 49 处** —— common 7/12、notes 3/11、search 4/9、learning 2/7（`learning_add_sheet_test` 2、`learning_list_page_test` 5）、onboarding 1/1（`first_launch_gate_test`）、classroom 1/2、splash_screen 1/7（新口径首次纳入）。全库 `lib/` 设计令牌审计 490/84 → **346 处 / 72 文件**（focus 清零 144 处），`token-allow` 豁免 41 处。
- **focus 走查结果（已完成，修复 commit 39269b1）**：6 个场景明/暗 12 张图全部人工复核通过（专注首页、专注统计看板、清空历史玻璃确认弹窗、完成庆祝弹窗、分享海报、播放器专注面板）。首轮走查发现并修复 3 个问题：统计趋势图 Canvas 坐标文字只传 `fontSize` 未带字体族（显示成方块）→ 改传主题 `textTheme.labelSmall` 的完整 `TextStyle`（`_focusTrendLabelStyle`），分享卡趋势图同样传 `DefaultTextStyle` 字体族；分享海报浅色图左上角 app icon 未解码（`Image.asset` 在 FakeAsync 下未完成）→ 海报场景改在 `runAsync` 内推进帧；完成弹窗 🎉 因 CI 无 emoji 字体显示豆腐块 → CI 安装 `fonts-noto-color-emoji`，字体助手可选加载 `NotoColorEmoji` 并加入 capture 的 `fontFamilyFallback`。修复后重跑 workflow_dispatch（run 52976435904）4/4 成功，12 张图复核通过。

### common 批次（common commit）

- 范围：common 共用组件层 = `lib/core/ui` + `lib/core/widgets` + `lib/features/common`，**35 处 / 10 文件**（不是口头估算的 334/66 对应的 12 处 / 6 文件：common 层没有这个规模的天然子集）。全库 `lib/` 设计令牌审计 **346 处 / 72 文件 → 311 处 / 62 文件**（清零 35 处，`token-allow` 豁免 41 → 43）。
- 清零文件（10）：`lib/core/ui/app_aurora_background.dart`(4)、`app_button.dart`(1)、`app_empty_state.dart`(1)、`app_fade_in.dart`(1)、`app_skeleton.dart`(2)、`lib/core/widgets/editable_card_board.dart`(7)、`editable_card_tile.dart`(9)、`home_theme_background.dart`(7)、`lib/features/common/video_favorites_batch_dialog.dart`(2)、`video_save_destination_dialog.dart`(1)。
- tokens 增量（`lib/theme/tokens.dart`）：`motion.auroraDrift`(20s)/`staggerStep`(40ms)/`cardWiggle`(920ms)/`cardShift`(160ms)/`cardBurst`(360ms)；`opacity.auroraGlow`(0.10)/`auroraGlowSecondary`(0.07)/`auroraGlowTertiary`(0.05)/`auroraGlowFadeEnd`(0)/`skeletonBase`(0.07)/`skeletonHighlight`(0.13)/`sectionTitleDim`(0.45)。动画控制器时长改在 `didChangeDependencies` 读 token（`AppAuroraBackground`、`EditableCardBoard`、`_DashboardCardPlacementState`、`_EditableCardTileState`）；`_CardShardPainter` 增加 `curve` 字段（`context.motionCurve(motion.easeOutCubic)` 由 build 传入）。
- 域色预判：**不新建 `palettes/common.dart`**。common 是跨 feature 共用层，没有「common 专属、不随明暗」的内容型色；`home_theme_background` 的渐变/星色用既有 `AppSemanticColors.homeGradientTop/homeGradientBottom/festivalStar`；`editable_card_tile` 的 `Colors.red` → `context.tokens.colors.error`，`Colors.white` → `AppPalette.white`（截图散片淡出用，非域色）。
- 圆角：`editable_card_tile` 拖动反馈 `BorderRadius.circular(16)` → `context.tokens.radii.card`(22，与卡片主题圆角一致，v1.9.1 起卡片统一 22)；`editable_card_board` 分组改名点击热区 6 → `radii.xs`；`video_save_destination_dialog` 18 → `radii.section`；`video_favorites_batch_dialog` 12 → `radii.panelSmall`。
- `token-allow`：本批新增 **2 处**（41 → 43）—— `lib/core/widgets/editable_card_board.dart:472` `Duration(milliseconds: 16)`（拖动边缘自动滚动 60fps 轮询，逻辑调度节拍）、`lib/features/common/video_favorites_batch_dialog.dart:264` `Duration(seconds: 30)`（lookupVideo 逐条详情查询超时）。两处已进附录表。
- 测试壳：common 组 7 文件 / 12 处全部换 `appTestApp`（adaptive_two_column_list 1、core_ui_motion 2、design_tokens 2、drag_checkbox_selection 2、editable_card_board 1、flutter_video_frame_capture 3、video_save_destination_dialog 1）。`core_ui_motion_test` 的深色壳与 `design_tokens_test` 的 `AppTheme.dark()` 壳改 `themeMode: ThemeMode.dark`；`design_tokens_test` 的「缺少扩展时触发断言」保留 `theme: ThemeData()`。
- **CI 渲染走查**：新增 `test/common_theme_capture_test.dart`，4 个场景明/暗各 1 张 —— 公共组件样张（AppButton 四态/AppCard 三档/AppSkeleton/AppEmptyState）、国庆首页主题背景（`AppTheme.nationalDayRed` + `HomeThemeBackground`）、可编辑卡片看板编辑态（`EditableCardBoard.initialEditing: true`）、视频保存目标对话框；`workflow_dispatch` 增加 `common_scenarios` 列表（`captures/profile-theme` 同一 artifact）。
- 统一口径核对（common commit 后）：剩余 **11 文件 / 32 处** —— notes 3/11、search 4/9、learning 1/2（`learning_add_sheet_test` 2）、onboarding 1/1（`first_launch_gate_test`）、classroom 1/2（`course_page_test`）、splash_screen 1/7。全库 `lib/` 设计令牌审计 **311 处 / 62 文件**，`token-allow` 豁免 43 处。
- **意外顺带修复**：`test/learning_list_page_test.dart` 5 处裸壳在 common 批之后失败（`AppSkeleton` 改读 `context.tokens` 后裸 `MaterialApp` 无 `AppSemanticTokens` 触发断言，3 个用例红）→ 该文件 5 处一并换 `appTestApp`（其中 2 处 `theme: AppTheme.dark()/light()` 改走 `appTestApp(theme: ...)`，语义不变）。统一口径因此从 12/37 降到 11/32（不是 common 组清单内的 12 处）。

### notes 批次（notes commit）

- 范围：notes 域 `lib/features/notes`（**6 个文件 / 107 处审计命中**，非 checklist 测试壳的 3 文件/11 处）。全库 `lib/` 设计令牌审计 **311 处 / 62 文件 → 204 处 / 56 文件**（清零 107 处）；checklist 测试壳剩余 **11 文件 / 32 处 → 8 文件 / 21 处**。两套口径独立计数。
- 清零文件（6）：`video_note_share_preview.dart`(74)、`video_note_composer.dart`(14)、`video_note_detail_page.dart`(12)、`video_notes_page.dart`(4)、`video_note_list_tile.dart`(2)、`video_note_frames_view.dart`(1)。
- **域色预判与 palette 边界**：笔记列表/详情/编辑页全部走 `context.tokens` 与 `ColorScheme`（高亮关键词用 `colors.primary`，封面占位底色复用 `colors.surfaceContainerHighest`），**无荧光笔/标签专属全局色**；只有 `video_note_share_preview.dart` 的「纸页 / 经典」长图导出画布是固定美术稿、不随明暗变化，故新建 **`AppNotesPalette`**（`lib/theme/palettes/notes.dart`）并**单独成 commit** 先落库。画布纯白色 `onClassic` 直接引用 `AppPalette.white`（不重复定义纯白）；预览弹窗外壳中跟随明暗/seedColor 的部分仍走语义 token（按钮 `accent` 默认蓝时取 `paperAccent`，其他 seed 时取 `colors.primary`，前景 `AppMediaPalette.onMedia` 或 `colors.onPrimary`）。
- tokens 增量：`sizes.notePartLabelFontSize`(16，仅笔记 P 角标) + `opacity.sourceCardFill`(0.70) + `opacity.widePaneFill`(0.72)。`AppNotesPalette` 增补 `fontPaperCaption`(11.5)。
- **`video_note_list_tile.dart` 处理**：确认在 notes 批范围内；**保留 `Card`（不换裸 AppCard）**、保留 `shape: RoundedRectangleBorder(borderRadius: context.tokens.radii.card, side: selectedHere ? BorderSide(color: colors.primary, width: 1.5) : BorderSide.none)` 与 `clipBehavior: Clip.antiAlias`、`InkWell` 长按/删除菜单/选择态 `MergeSemantics` 语义。封面 `borderRadius.circular(5)` → `radii.xs`(6)。新增单测断言未选中态 `Card.shape` 圆角 22、`side == BorderSide.none`。
- **玻璃**：简单确认型 4 处改 `showAppGlassDialog` + `AppGlassAlertDialog` —— 列表删除笔记、详情删除笔记、详情退出未保存确认、正文外链确认（原 `SelectableText` 链接改为正文纯文本 `uri.toString()`，可滚动）。**保留不透明**：笔记分享预览 Dialog（预览复杂画布，非确认型）、导出格式选择底部面板（选择型，非确认型）；`dialogTheme` 未改，笔记列表项零玻璃（有测试断言列表项 `BackdropFilter` 为 0）。
- **CI 渲染走查**：新增 `test/notes_theme_capture_test.dart`，4 个场景共 10 张明/暗截图 —— 笔记列表卡片（明暗 2）、笔记删除确认玻璃弹窗（明暗 2）、笔记详情工作台（明暗 2）、笔记分享海报纸页与经典长图（2 款 × 明暗 = 4）；`workflow_dispatch` 增加 `notes_scenarios` 列表。
- **notes 走查结果（已完成，修复 commit `006ec54`）**：4 场景 10 张明/暗截图全部人工复核通过（笔记列表卡片明暗、删除笔记玻璃确认弹窗明暗、笔记详情工作台明暗、纸页与经典分享长图各明暗）。首轮走查发现并修复 1 个问题：分享海报场景在固定 390 宽视口下 `RenderFlex overflowed by 28 pixels`（自适应高度长图）→ `test/notes_theme_capture_test.dart` 海报场景视口改 `Size(460, 1500)`。**性质确认（夹具，不是产品 bug）**：`VideoNoteShareCard` 导出画布为固定设计宽度（纸页 390、经典 420），产品预览弹窗内用 `FittedBox(fit: BoxFit.scaleDown)` 按 390 宽手机的可用宽度等比缩放，真实用户不会溢出；只是 capture 夹具直接渲染未缩放卡片却沿用 390 视口，属于测试视口选错。除改夹具视口（460 已大于卡片固定宽度 420）外，另在 `test/video_notes_page_test.dart` 增加 390×844 下打开分享预览弹窗无异常的回归测试；产品布局未改。Phase 5 收口时此 28px 不算未修产品 bug。修复后重跑 `workflow_dispatch`（run 53151830078）4/4 成功（Dart analyze / Dart test / Android debug / Windows debug），10 张图复核通过。
- **`token-allow` 与全量回归**：本批 **0 新增** `token-allow`，总数仍为 **43**（与 `precheck.py` 新接入的 `tool/check_token_allow.py` 三方一致校验通过）。notes 批迁移前已在 dev 基线跑全量 Dart test（CI run 53137408309 的 Dart test / analyze / Android / Windows 全绿）；notes 批 commit 后同样以 CI `Dart test` 全量回归验证涟漪（本地无 Flutter SDK）。另核对 `VideoNoteComposer` 的引用方测试（`player_v18_visual_test`、`widget_test` 内联笔记用例）均已在 `appTestApp` 下运行，无新增缺 token 风险；未触碰 common 组件签名。
- 统一口径核对（notes commit 后）：剩余 **8 文件 / 21 处** —— search 4/9（`review_pr29_regression_test` 1、`search_content_filter_test` 5、`search_multi_part_fallback_test` 2、`search_page_layout_test` 1）、learning 1/2（`learning_add_sheet_test`）、onboarding 1/1（`first_launch_gate_test`）、classroom 1/2（`course_page_test`）、splash_screen 1/7。全库 `lib/` 设计令牌审计 **204 处 / 56 文件**，`token-allow` 豁免 **43 处**。后续批次顺序按建议：**learning + onboarding + classroom 合并批（实际 3 文件 / 5 处，原写 4/5 有误）→ search（4/9）→ splash（1/7，放最后单独做冷启动无闪烁走查）**。

### learning + onboarding + classroom 合并批（合并批 commit）

- **范围（测试壳 + lib 一并迁移，不再口径混用）**：
  - checklist 测试壳 **3 文件 / 5 处**：`learning_add_sheet_test.dart`(2)、`first_launch_gate_test.dart`(1)、`course_page_test.dart`(2)。合并批后 checklist 剩余 **5 文件 / 16 处** = search 4/9 + splash 1/7。
  - `lib/` 业务代码 **5 文件 / 27 处**：learning 3 文件 25 处（`learning_list_page.dart` 12、`learning_folder_appearance.dart` 11、`learning_add_sheet.dart` 2）、onboarding 1 文件 1 处（`first_launch_gate.dart`）、classroom 1 文件 1 处（`purchased_courses_page.dart`）。全库 `lib/` 设计令牌审计 **204 处 / 56 文件 → 177 处 / 51 文件**。
- **域色与 palette 边界**：仅学科分组的 7 个固定外观色（用户保存的 `colorId` 对应色板，不随明暗/seedColor 变化）新建 **`AppLearningPalette`**（`lib/theme/palettes/learning.dart`，单独 commit 落库）；徽标黑/白混合基色用 `AppPalette.black` / `AppPalette.white`，页面其余颜色/圆角/进度条全部走 `context.tokens` / `ColorScheme`。无业务文件自造 token。
- **玻璃**：确认/信息型弹窗 **7 处**改 `showAppGlassDialog` + `AppGlassAlertDialog` —— 学习清单移除单个分 P、移除所选任务、删除学科分组、批量添加部分视频详情读取失败（2 处）、首次启动大屏布局引导、登录引导。**保留不透明**：学习清单「移动到学科分组」`SimpleDialog`（选择型）、读取所选视频分 P 的进度弹窗（加载态）、已购课程「打开课程链接」`AlertDialog`（输入型）。`dialogTheme` 未改仍不透明；列表卡片/分组项零玻璃（截图断言 `BackdropFilter` 为 0）。
- **`token-allow`**：本批新增 **4 处**（**43 → 47**，三方一致）：`learning_list_page.dart:889` 最近 7 天本周统计窗口、`learning_add_sheet.dart:189` 单条视频详情 30s 超时、`learning_add_sheet.dart:461` 合集列表 30s 超时、`first_launch_gate.dart:91` 协议阅读倒计时每秒刷新。全部为逻辑时长/超时，非视觉动效。
- **`check_token_allow.py` 强制门**：已接入 `tool/precheck.py` 与 `.github/workflows/ci.yml` 的 `Dart analyze` job（独立步骤 `Check token-allow consistency`），本地和 CI 双门禁。**fail 处理**：脚本报 `附录缺少/多余` 或数量不一致时，按源码当前 `token-allow` 行号同步更新本节附录表格行号/摘要（同一 commit 提交），不得删除源码注释绕过；若某处已迁移为语义 token/动效 token，则删注释并同时删附录行；仅当确实新增逻辑定时/超时/业务约束时才同时加注释与附录行。
- **CI 渲染走查**：新增 `test/learning_theme_capture_test.dart`（场景：学习清单与分组徽标、删除分组玻璃确认弹窗、首次启动协议页、已购课程页，明/暗各 2 = 8 张），`workflow_dispatch` 增加 `learning_scenarios` 列表并上传同一 artifact。
- **合并批走查结果（已完成，commit `32bb675`）**：4 场景 8 张明/暗截图全部人工复核通过（学习清单与分组徽标明暗、删除学科分组玻璃确认弹窗明暗、首次启动用户协议页明暗、已购课程页明暗）。首轮走查发现并修复 2 个问题：① `learning_list_page.dart` 引入 `glass.dart` 与 `core/ui/ui.dart` 重复触发 `unnecessary_import` → 删除重复 import；② 删除分组场景在 390 宽视口下 `manage-learning-folder-*` 图标在横向滚动区外点不到 → capture 测试先 `ensureVisible` 再点击。修复后重跑 `workflow_dispatch`（run 53165361661，head `32bb675`）4/4 成功（Dart analyze / Dart test / Android debug / Windows debug），8 张图复核通过。
- **统一口径核对（合并批 commit 后）**：剩余 **5 文件 / 16 处** —— search 4/9（`review_pr29_regression_test` 1、`search_content_filter_test` 5、`search_multi_part_fallback_test` 2、`search_page_layout_test` 1）、splash 1/7（`splash_screen_test`）。全库 `lib/` 设计令牌审计 **177 处 / 51 文件**，`token-allow` 豁免 **47 处**。

### Phase 3b 剩余 `lib/` 审计分布（合并批后 177 处 / 51 文件）

口径：`python3 tool/check_design_tokens.py` 非豁免命中（`lib/theme/` 与 `lib/core/theme/` 排除），按模块分组；与 checklist 测试壳口径独立。

| 模块 | 合并批前（204/56） | 合并批后（177/51） | 明细文件（命中数） |
| --- | ---: | ---: | --- |
| `lib/features/search` | 22 处 / 3 文件 | 22 / 3 | `search_page.dart`(17)、`search_video_row.dart`(3)、`content_block_actions.dart`(2) |
| `lib/features/learning` | 25 处 / 3 文件 | 0 / 0 | `learning_list_page.dart`(12)、`learning_folder_appearance.dart`(11)、`learning_add_sheet.dart`(2) → 合并批清零 |
| `lib/features/splash` | 9 处 / 1 文件 | 0 / 0 | `splash_screen.dart`(9) → splash 批清零 |
| `lib/features/shell` | 8 处 / 1 文件 | 8 / 1 | `main_shell.dart`(8) |
| `lib/features/profile` | 6 处 / 1 文件 | 6 / 1 | `double_tap_regions_page.dart`(6) |
| `lib/features/onboarding` | 1 处 / 1 文件 | 0 / 0 | `first_launch_gate.dart`(1) → 合并批清零 |
| `lib/features/classroom` | 1 处 / 1 文件 | 0 / 0 | `purchased_courses_page.dart`(1) → 合并批清零 |
| `lib/services` | 110 处 / 36 文件 | 110 / 36 | 热点：`windows_playback_service.dart`(11)、`course_cache_access.dart`(9)、`bilibili_course_service.dart`(8)、`subscription_service.dart`(8)、`resumable_media_download.dart`(7)、`desktop_player_overlay_service.dart`(6)、`image_resource_cache.dart`(6)、`windows_official_login_service.dart`(5) 等 |
| `lib/models` | 18 处 / 7 文件 | 18 / 7 | 热点：`focus_statistics.dart`(6)、`player_overlay_data.dart`(4) 等 |
| `lib/app.dart` + `lib/main.dart` | 4 处 / 2 文件 | 4 / 2 | `app.dart`(3)、`main.dart`(1) |
| **合计** | **204 / 56** | **146 / 47** | notes 批后 → splash 批后（合并批 177/51 → search 155/48 → splash 146/47）；Phase 5 收口目标为 0 |

### Phase 3b 收口条件（两线独立验收）

- **线 A（Phase 3b 软指标）——已达成**：本清单裸 `MaterialApp` 测试壳清零 = search（4 文件/9 处）+ splash（1 文件/7 处）迁完；**splash 批后剩余 0 文件 / 0 处**。
- **线 B（Phase 5 硬指标）**：`lib/` 设计令牌审计（`check_design_tokens.py`）清零；splash 批后剩余 **146 处 / 47 文件**（另行按 Phase 5 批次/规则处理，不在 Phase 3b 内清零）。
- 两条线分别计数、分别验收；**不得再用一个数去减另一个数**（例如把测试壳剩余 16 当成 lib 减少量）。Phase 3b 完成 = 线 A 清零，不代表线 B 清零。
- `token-allow` 三方一致（注释 = 审计豁免 = 附录）始终由 precheck + CI `Check token-allow consistency` 强制，splash 批后计数为 **52**。


### 后续批次注意事项（search / splash）

- **search（测试壳 4/9；lib 22/3）**：lib 命中 `search_page.dart`(17)、`search_video_row.dart`(3)、`content_block_actions.dart`(2)，同样按「域色进 `palettes/`、语义色/圆角/动效进 `tokens.dart`、不在业务文件造 token」迁移；若出现内容型固定色先判定是否用户数据/固定美术稿，再决定是否新建 `AppSearchPalette`。确认/信息型弹窗走玻璃，输入/选择/预览弹窗保留不透明，list item 零玻璃。
- **splash（测试壳 1/7；lib 9/1；放最后单独批）**：除常规 lib 清零与明暗截图外，走查重点**新增两条 Phase 2 验收复核项**：
  1. **冷启动首帧无主题闪烁**：验证 Phase 2 `AppThemeBootstrap` 预读恢复路径（用户选择深色 → 冷启动首帧即为深色，不先闪浅色再切）；
  2. **启动页笔迹/品牌色在明暗 + 用户选择非系统主题下正确**：当前 `splash_screen.dart` 用 `Theme.of(context).brightness == Brightness.dark` 分支选 `Color(0xFFFFB3C8)`/`Color(0xFFFB7299)`，且背景硬编码 `Colors.white`；迁移时改语义 token/域调色板，并验证「系统浅色 + 用户选深色」「系统深色 + 用户选浅色」两种组合下启动页颜色跟随用户主题而非系统亮度。

### search 批次（search commit）

- **范围（测试壳 + lib 一并迁移）**：
  - checklist 测试壳 **4 文件 / 9 处**：`review_pr29_regression_test.dart`(1)、`search_content_filter_test.dart`(5)、`search_multi_part_fallback_test.dart`(2)、`search_page_layout_test.dart`(1)。search 批后 checklist 剩余 **1 文件 / 7 处**（仅 splash）。
  - `lib/` 业务代码 **3 文件 / 22 处**：`search_page.dart`(17)、`search_video_row.dart`(3)、`content_block_actions.dart`(2)。全库 `lib/` 审计 **177 处 / 51 文件 → 155 处 / 48 文件**。
- **域色预判**：**不新建 `palettes/search.dart`**。三个文件无「搜索专属、不随明暗、不被其他层复用」的固定美术稿色：候选词/用户认证高亮走 `colors.primary`，等级角标走 `colors.primaryContainer`，历史 chip 走 `surfaceContainerHighest`，封面角标/占位图标复用既有 **`AppMediaPalette`**（`badgeSoft`/`onMedia`/`loadingScrim`，与收藏/历史/播放器同口径），其余圆角/时长走 `context.tokens`。
- **玻璃**：确认型弹窗 2 处改 `showAppGlassDialog` + `AppGlassAlertDialog`（清空搜索历史确认、取消加入学习清单确认）；筛选面板、用户搜索类型底部面板保留不透明（选择型）；`dialogTheme` 未改，搜索结果列表项零玻璃（截图断言 `BackdropFilter` 为 0）。
- **`token-allow`**：本批新增 **4 处**（**47 → 51**，三方一致）：`search_page.dart:281` 候选词输入防抖 350ms、`:1385/:1392/:1398` 发布日期相对时间 1 小时/1 天/7 天换算；均为逻辑时长。搜索错误提示 3 秒改走 `context.tokens.motion.snackBar`、屏蔽反馈 4 秒/8 秒改走 `context.tokens.motion.snackBarNotice`（无障碍 ×2）。
- **涟漪排查**：引用 `SearchPage`/`SearchVideoRow` 的其他测试（`app_text_scale_test`、`tablet_layout_test`、`user_search_test`、`widget_test`）均已使用 `appTestApp`；`widget_test.dart` 未新增裸壳。CI `Dart test` 跑全量回归。
- **CI 渲染走查**：新增 `test/search_theme_capture_test.dart`，4 场景共 8 张明/暗截图 —— 搜索结果高亮/匹配文字（候选词前缀高亮）、搜索框聚焦态（2px 主色描边）、空结果状态（无历史）、搜索历史与候选词列表；`workflow_dispatch` 增加 `search_scenarios` 列表。
- **统一口径核对（search commit 后）**：剩余 **1 文件 / 7 处**（`splash_screen_test.dart`）；全库 `lib/` 审计 **155 处 / 48 文件**，`token-allow` 豁免 **51 处**。
- **search 走查结果（已完成，commit `00fa79e`）**：4 场景 8 张明/暗截图全部人工复核通过（搜索框聚焦态明暗 2px 主色描边、候选词前缀高亮与历史 chip 明暗、搜索历史与候选词列表明暗、空结果状态明暗）。首轮走查发现并修复 1 个问题：空结果场景断言文案与真实空态不符（提交搜索后进入「已加载结果中暂无符合筛选条件的视频。」分支，而非初始无结果文案）→ 修正 capture 断言。修复后重跑 `workflow_dispatch`（run 53290310189，head `00fa79e`）4/4 成功（Dart analyze / Dart test / Android debug / Windows debug），8 张图复核通过。

### splash 批次（Phase 3b 收口）

- **范围**：测试壳 **1 文件 / 7 处**（`test/splash_screen_test.dart`）；`lib/` **1 文件 / 9 处**（`lib/features/splash/splash_screen.dart`）。全库 `lib/` 审计 **155 处 / 48 文件 → 146 处 / 47 文件**；checklist 测试壳 **1 文件 / 7 处 → 0 文件 / 0 处（Phase 3b 测试壳线收口）**。
- **`splash_screen.dart` 逐处迁移**：背景 `Colors.white` → `context.tokens.colors.splashBackground`（恒白，**不随明暗/seed 变化**）；笔迹色 `brightness ? Color(0xFFFFB3C8) : Color(0xFFFB7299)`（按 brightness 分支）→ `context.tokens.colors.splashInk`（随用户强调色与明暗变化，与 Phase 2 主题恢复一致）；曲线 `Curves.easeInOutCubic` → `context.motionCurve(tokens.motion.easeInOutCubic)`（减弱动态退化为线性）；时长 token 化：`motion.splashWrite(1600ms)` / `splashHold(400ms)` / `splashSwitch(320ms)`，动画控制器时长改在 `didChangeDependencies` 读 token；预热超时 8 秒进 `token-allow`（`splash_screen.dart:111`）。迁移后 `splash_screen.dart` 零 `Colors.` / 零 `AppPalette.` 直接引用。
- **测试壳**：`splash_screen_test.dart` 7 处裸 `MaterialApp` 全换 `appTestApp`（深色用例改 `themeMode: ThemeMode.dark`）；**新增 2 条 `initialTheme` 非系统主题用例**：① 系统浅色 + 用户选深色 → 首帧 `Theme.brightness == dark`、`splashBackground == AppPalette.white`（Scaffold 背景白）、笔迹色 == `splashInk`；② 系统深色 + 用户选浅色 → 首帧 `brightness == light`、背景仍白、笔迹色 == `splashInk`。把 Phase 2 首帧恢复与恒白约束绑定验证。
- **原生启动屏配置检查（两端均白底，无需改代码）**：
  - Android：`values/colors.xml` 与 `values-night/colors.xml` 的 `splash_background` 均为 `#FFFFFF`；`values/styles.xml` 与 `values-night/styles.xml` 的 `LaunchTheme.windowBackground` 均指向 `@drawable/launch_background`（`splash_background` 白底 + `drawable-nodpi/splash_background.png`，图四角纯白 255/255/255）；`values-v31` 与 `values-night-v31` 的 `windowSplashScreenBackground` 均为 `@color/splash_background`，图标为透明 1dp 占位。`values-night` 的 `LaunchTheme` parent 为 `Theme.Black.NoTitleBar` 但 `windowBackground` 已覆盖为白色 drawable，不影响底色。
  - iOS：`LaunchScreen.storyboard` 的 `backgroundColor` 为 `white="1"`（纯白，固定白底，无 dark appearance 变体）；`LaunchSplash` 图四角纯白。无深色 launch 变体。
  - Linux 桌面 runner `my_application.cc:147` 的 FlView 背景为 `#000000`（仅桌面窗口首帧前，属既有桌面行为，非移动冷启动闪烁；记录为 Phase 5 可选清理项）。
- **冷启动时序走查（真机/模拟器）**：见下方「splash 冷启动走查」条目。
- **`token-allow`**：本批新增 **1 处**（**51 → 52**，三方一致）：`splash_screen.dart:111` 启动预热 8 秒逻辑超时。
- **玻璃**：本批不涉及弹窗，`dialogTheme` 未改仍不透明。
- **CI 渲染走查**：新增 `test/splash_theme_capture_test.dart`，2 场景共 4 张截图 —— 启动页明暗 2（`splash-light/dark`）、冷启动首帧主题恢复 2（`splash-cold-systemlight-userdark` / `splash-cold-systemdark-userlight`）；`workflow_dispatch` 增加 `splash_scenarios` 列表。
- **统一口径核对（splash commit 后）**：测试壳 **0 文件 / 0 处**（Phase 3b 收口）；全库 `lib/` 审计 **146 处 / 47 文件**，`token-allow` 豁免 **52 处**。

### splash 冷启动走查（真机/模拟器）

**状态：⏳ 待人工在真机/模拟器执行（本机环境无法完成——无 Flutter SDK，无 Android 模拟器/emulator，adb 为 x86 二进制无法在 aarch64 运行，手机操控开关处于关闭状态），不冒充已走查。**

已完成的替代证据（CI 可测部分）：
- `test/splash_screen_test.dart` 新增 2 条 `initialTheme` 用例（系统浅色+用户选深色 / 系统深色+用户选浅色）：首帧 `Theme.brightness` 跟随用户选择、`splashBackground == AppPalette.white`、Scaffold 背景恒白、笔迹色 == `splashInk`。
- `test/splash_theme_capture_test.dart` 的 `冷启动首帧主题恢复截图` 场景（`splash-cold-systemlight-userdark` / `splash-cold-systemdark-userlight`）：通过 `appTestApp(themeMode: ThemeMode.system, initialTheme: AppThemeBootstrap(...))` 模拟系统亮度与用户选择，验证首帧 Theme 与笔迹色。
- 原生启动屏配置静态核对（见上条：Android/iOS 两端均恒白）。

**真机/模拟器走查清单（需人工执行后把结论回填本条）**：
1. **系统浅色 + 用户选深色，冷启动**：手机系统设为浅色，App 内 设置 → 外观 选「深色」；杀进程冷启动。观察：原生启动屏白底 → Flutter 首帧白底（`splashBackground` 恒白）→ 手写笔迹为深色强调色（`splashInk`）→ 进入首页为深色，**无「白→暗」闪一下**。
2. **系统深色 + 用户选浅色，冷启动**：手机系统设为深色，App 内选「浅色」；杀进程冷启动。观察：原生白屏 → Flutter 首帧白底 → 笔迹为浅色强调色 → 首页浅色，**无「白→暗」或「暗→白」闪烁**。
3. 可选：系统深色 + 用户选「跟随系统」冷启动（应白屏→深色首页，笔迹深色强调色）。
4. 记录方式：手机屏幕录制或逐帧截图，写入本条并注明设备型号/系统版本/日期。

- **splash 走查结果（CI 渲染部分已完成，commit `d081a32`）**：`test/splash_theme_capture_test.dart` 2 场景 4 张截图人工复核通过 —— `splash-light`（浅色强调笔迹粉色 #FB7299 / 白底）、`splash-dark`（深色强调笔迹浅粉 / 白底）、`splash-cold-systemlight-userdark`（系统浅色+用户选深色 → 首帧深色主题、白底、深色 splashInk）、`splash-cold-systemdark-userlight`（系统深色+用户选浅色 → 首帧浅色主题、白底、浅色 splashInk）；4 张图背景均纯白（恒白约束生效）。修复后重跑 `workflow_dispatch`（run 53300235440，head `d081a32`）4/4 成功（Dart analyze / Dart test / Android debug / Windows debug）。**真机/模拟器时序走查仍待人工执行（见上条）**。

### splash 批固定约束（不可违反）

- **`splashBackground` 恒白**：原生启动屏恒白，`context.tokens.colors.splashBackground` 在明/暗语义映射中都是 `AppPalette.white`。**禁止**改成 `surfaceCanvas` 或按 `Theme.of(context).brightness` 分支变暗色，否则冷启动出现「原生白屏 → 应用黑屏」闪烁。迁移 `splash_screen.dart` 的 `Colors.white` 背景时直接用 `context.tokens.colors.splashBackground`。
- **`splashInk` 可随强调色变**，但背景必须恒白。
- splash 批走查仍保留两条 Phase 2 复核项：① 冷启动首帧无主题闪烁（`AppThemeBootstrap` 预读恢复）；② 系统明暗与用户非系统主题组合下启动页笔迹/品牌色正确。

### Phase 5 预盘点：`lib/services`（110 处 / 36 文件，search 批后仍为最大块）

- **建议时间点**：splash 批完成后（Phase 3b 收口）、Phase 4 开工前，对 `lib/services` 做一次逐文件盘点，结果决定 Phase 5 工期。
- **分类口径**：① 真美学值（硬编码颜色/圆角/字号/曲线等，需迁 `context.tokens` 或 `palettes/`）；② 逻辑时长（requestTimeout、缓存 TTL、轮询周期等，标 `token-allow` 或明确豁免规则，不必改成 motion token）；③ 可删的冗余硬编码（重复/无效字面量）。
- **注意**：`check_design_tokens.py` 的 `literal_duration` 规则会把逻辑超时也计入，当前 155 处中 duration 占比最高，盘点时优先区分逻辑时长与视觉动效，避免误改。

### `token-allow` 附录（当前累计 52 处，全部为逻辑定时/超时/业务约束/系统回调）

subscriptions 批：24 处（含历史页 100ms 纯调度时钟偏移，注释已明确无视觉动画）。

> 检索方式：**以第 2 列「上下文摘要 + token-allow 理由」为主要查找依据，第 1 列行号为辅助定位**；行号漂移时按摘要搜索即可。
> 一致性校验：每次提交前 `python3 tool/precheck.py` 已自动调用 `tool/check_token_allow.py`，强制核对「行内 `token-allow` 注释行数 = `check_design_tokens.py` 豁免处数 = 附录表格行数」且三者逐行行号一致、摘要非空。focus 批新增 17 处，全部为逻辑时长/业务约束/缓存 TTL，无视觉停留或动效曲线（礼花曲线走 `context.motionCurve`、纸屑圆角走 `AppFocusPalette.confettiPieceRadius`，均未进 allow）。common 批新增 2 处（自动滚动 16ms 轮询节拍、lookupVideo 30s 超时），共 43 处；合并批新增 4 处（学习清单 7 天统计窗口、批量读取详情 30s 超时 ×2、协议倒计时 1s 周期），共 47 处；search 批新增 4 处（候选词输入防抖 350ms、发布日期相对时间 1 小时/1 天/7 天换算），共 51 处；splash 批新增 1 处（启动预热 8 秒逻辑超时），共 **52 处**；当前注释行数与审计豁免命中数一致。CI 的 `Dart analyze` job 与本地 `precheck.py` 均运行 `tool/check_token_allow.py`，失败时按源码新行号同步附录或删除已迁移项（见合并批条目）。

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
| `lib/features/subscriptions/subscription_history_page.dart:55` | `100, // token-allow: 纯调度时钟偏移（防定时器早于 deadline 几毫秒触发空转），无视觉动画` | 纯调度时钟偏移，无视觉动画 |
| `lib/features/focus/focus_completion_dialog.dart:115` | `const Duration(minutes: 5), // token-allow: 业务产品时长，续时固定 5 分钟` | 业务产品时长，完成后续时固定 5 分钟 |
| `lib/features/focus/focus_dashboard.dart:271` | `const Duration(minutes: 5), // token-allow: 业务产品时长，每次续时固定 5 分钟` | 业务产品时长，续时固定 5 分钟 |
| `lib/features/focus/focus_interruption_dialog.dart:27` | `const Duration(minutes: 5); // token-allow: 逻辑阈值，剩余 5 分钟视为临近结束` | 逻辑阈值，临近结束判定 |
| `lib/features/focus/focus_interruption_dialog.dart:252` | `const Duration(minutes: 5), // token-allow: 逻辑超时，等待系统设置返回兜底 5 分钟` | 逻辑超时，等待系统设置返回兜底 |
| `lib/features/focus/focus_interruption_dialog.dart:302` | `const Duration(days: 365), // token-allow: 逻辑日期范围，提醒最多排期一年` | 逻辑日期范围，提醒最多排期一年 |
| `lib/features/focus/focus_interruption_dialog.dart:312` | `now.add(const Duration(hours: 1)), // token-allow: 逻辑默认值，默认 1 小时后` | 逻辑默认值，提醒时间默认 1 小时后 |
| `lib/features/focus/focus_ruler_share_cards.dart:498` | `const hour = Duration(hours: 1); // token-allow: 逻辑单位换算，一小时刻度上限` | 逻辑单位换算，刻度尺 1 小时档 |
| `lib/features/focus/focus_statistics_page.dart:65` | `const Duration(days: 6), // token-allow: 逻辑日期范围，近 7 天窗口` | 逻辑日期范围，近 7 天窗口 |
| `lib/features/focus/focus_statistics_page.dart:68` | `const Duration(days: 29), // token-allow: 逻辑日期范围，近 30 天窗口` | 逻辑日期范围，近 30 天窗口 |
| `lib/features/focus/focus_timer_controller.dart:30` | `seconds: 1, // token-allow: 逻辑时钟周期，界面每秒刷新` | 逻辑时钟周期，每秒刷新 |
| `lib/features/focus/focus_timer_controller.dart:44` | `minutes: 1, // token-allow: 业务约束，最短专注 1 分钟` | 业务约束，最短专注 1 分钟 |
| `lib/features/focus/focus_timer_controller.dart:47` | `hours: 3, // token-allow: 业务约束，单次最长专注 3 小时` | 业务约束，单次最长专注 3 小时 |
| `lib/features/focus/home_collection_card.dart:378` | `minutes: 2, // token-allow: 逻辑缓存有效期，远端合集目录缓存 2 分钟` | 逻辑缓存有效期 |
| `lib/features/focus/home_collection_card.dart:837` | `const Duration(minutes: 5) && // token-allow: 逻辑缓存有效期，关注列表缓存 5 分钟` | 逻辑缓存有效期 |
| `lib/features/focus/player_focus_sheet.dart:137` | `minutes: 25, // token-allow: 业务产品时长，25 分钟预设专注档` | 业务产品时长，预设 25 分钟档 |
| `lib/features/focus/player_focus_sheet.dart:140` | `minutes: 45, // token-allow: 业务产品时长，45 分钟预设专注档` | 业务产品时长，预设 45 分钟档 |
| `lib/features/focus/player_focus_sheet.dart:193` | `const Duration(minutes: 5), // token-allow: 业务产品时长，每次续时固定 5 分钟` | 业务产品时长，续时固定 5 分钟 |
| `lib/core/widgets/editable_card_board.dart:472` | `const Duration(milliseconds: 16), // token-allow: 逻辑时长，拖动边缘自动滚动 60fps 轮询` | 逻辑时长，拖动边缘自动滚动 60fps 轮询 |
| `lib/features/common/video_favorites_batch_dialog.dart:264` | `const Duration(seconds: 30), // token-allow: 逻辑超时，逐条视频详情查询 30 秒上限` | 逻辑超时，逐条视频详情查询 30 秒上限 |
| `lib/features/learning/learning_list_page.dart:889` | `const Duration(days: 7), // token-allow: 逻辑时长，本周目标任务统计窗口（最近 7 天）` | 逻辑时长，本周目标任务统计窗口 |
| `lib/features/learning/learning_add_sheet.dart:189` | `const Duration(seconds: 30), // token-allow: 逻辑时长，单条视频详情读取超时` | 逻辑时长，单条视频详情读取超时 |
| `lib/features/learning/learning_add_sheet.dart:461` | `const Duration(seconds: 30), // token-allow: 逻辑时长，合集视频列表读取超时` | 逻辑时长，合集视频列表读取超时 |
| `lib/features/onboarding/first_launch_gate.dart:91` | `const Duration(seconds: 1), // token-allow: 逻辑时长，协议阅读倒计时每秒刷新` | 逻辑时长，协议阅读倒计时每秒刷新 |
| `lib/features/search/search_page.dart:281` | `const Duration(milliseconds: 350), // token-allow: 逻辑时长，候选词输入防抖` | 逻辑时长，候选词输入防抖 |
| `lib/features/search/search_page.dart:1385` | `const Duration(hours: 1) // token-allow: 逻辑时长，发布日期相对时间换算` | 逻辑时长，发布日期相对时间换算 |
| `lib/features/search/search_page.dart:1392` | `const Duration(days: 1) // token-allow: 逻辑时长，发布日期相对时间换算` | 逻辑时长，发布日期相对时间换算 |
| `lib/features/search/search_page.dart:1398` | `const Duration(days: 7) // token-allow: 逻辑时长，发布日期相对时间换算` | 逻辑时长，发布日期相对时间换算 |
| `lib/features/splash/splash_screen.dart:111` | `seconds: 8, // token-allow: 逻辑超时，启动预热最长等待 8 秒` | 逻辑超时，启动预热最长等待 8 秒 |

## 技术债 / 已知问题

- **Apple builds CI（Phase 3b 不阻塞；notes 批复核发现主因是 macOS runner 容量）**：历史上多次出现 `quality` 成功、ios/macos job `cancelled`（如 `96918ab` 后的 52500558403、52503261362、`70f5f5c` 后的 52978784705）。复核 GitHub check-run annotation 确认为 `"The job was not acquired by Runner of type hosted even after multiple attempts"` / `"Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."`（`macos-26` 臂架 runner 排队超时未获分配，job 内 steps 为空）。**最新 push `c5ef741` 的 Apple builds（run 53093927578）ios/macos/quality 已全部 success**。Phase 5 收口前仍需关注 `macos-26` 队列容量与并发取消策略（`concurrency` group `apple-dev` 连推时取消前序 run 也会表现为 cancelled），若 Phase 5 验收时有未取消的真实构建失败再针对性修复。
- **设备走查替代（CI 渲染走查）**：profile 批的视觉走查通过 GitHub Actions 的 Flutter widget test 真实引擎渲染明/暗 PNG（`test/profile_theme_capture_test.dart`，`FocuBili CI` 的 `workflow_dispatch`（手动触发，位于全量测试之前），artifact `profile-theme-captures`）并人工逐张检查，辅以玻璃滚动比例、媒体角标对比度与布局溢出断言。它不等同于 Android 真机截图走查；手动 APK 安装走查仍可作为补充。
- **profile 走查结果（已完成）**：6 个场景明/暗 15 张图全部通过并人工复核（明/暗个人中心、玻璃弹窗 60% 滚动、用户主页资料头与投稿角标、320px/180% 字号、收藏夹角标与占位、扫码登录二维码、WebView 登录页）。走查发现并修复 3 个真实问题：用户主页 320px/180% 大字号三处溢出（统计行改用 FittedBox、资料头高度按字号缩放、投稿卡按内容撑高）、WebView 登录页 WebView 区域补白底（`AppMediaPalette.webViewBackground`）、捕获测试字体回退与 path_provider/回环服务器夹具。修复后 6/6 场景通过。

- **Linux builds 基线红（push 触发；Phase 5 收口前处理）**：`.github/workflows/linux-build.yml:39` 固定 `flutter-version: '3.47.5'` 并跑 `dart format --output=none --set-exit-if-changed lib test tool/linux_runtime_probe.dart`。3.47.5 的 Dart formatter 会改动 `test/profile_theme_capture_test.dart`（与 CI 3.44.6 的格式输出不同）。已核对：**本仓代码在 3.44.6（`FocuBili CI` 的 analyze/test/build 全绿）与本地 Dart 3.12.2 下 `dart format` 均为 0 改动**，Linux builds 失败纯属 3.47.5 格式化器版本差异。Phase 5 收口前二选一：把 linux-build.yml 的 Flutter 版本对齐 `3.44.6`（最小改动），或全仓按 3.47.5 重跑 `dart format` 并同步 CI 版本（大 diff，需避开迁移批次冲突）。
- **TextPainter 字体族隐患（notes 批全局 grep 盘点；Phase 5 收口清单）**：`lib/` 共 22 处 `TextPainter(`（10 个文件），focus 批已修 7 处（`focus_share_preview` 3、`focus_statistics_page` 3、`focus_ruler_share_cards` 1），notes 批内其余 TextPainter 均无 Canvas 文字风险（见下）。剩余 4 处文件清单与批次安排：
  - **高风险 — `lib/features/player/player_danmaku_rendering.dart:169,182`**：`_DanmakuPainter.textStyleFor`（第 290 行）只给 `fontSize/fontWeight/height` 未带 `fontFamily/fontFamilyFallback`，且 TextPainter 在 Canvas 直接 `paint` 弹幕到播放器画面（`lib/` 全局唯一无字体族的 Canvas 直绘文字）→ 中文/emoji 可能豆腐块或字体不一致。**处理批次**：按钉点单独一个 commit 修掉（notes 批之后、search 批之前），把主题字体族注入 `_DanmakuPainter`。
  - **低风险 — `lib/features/profile/user_profile_page.dart:1180`**：`TextPainter` 仅用于测量标题高度判断 2 行溢出，不直接 `paint` 文字（实际渲染走带主题 `textTheme` 的 `Text`）；测量字宽在无 fontFamily 时可能有细微偏差。**处理批次**：Phase 5 收口。
  - **低风险 — `lib/features/player/player_layout_widgets.dart:355,376`**：`_PartTitleMarquee` 溢出测量 `widget.style`（调用方 `player_collection_view.dart:266` 传 `const TextStyle(fontWeight: w600, height: 1.25)`、`:272` 传 `TextStyle(color, fontSize)` 均无 fontFamily）；只用于测宽判定是否滚动，绘制用 `Text`。**处理批次**：Phase 5 收口（调用方补 `DefaultTextStyle` 或 `textTheme` 合并）。
  - **低风险 — `lib/features/player/player_layout_widgets.dart:532`**：`_AutoScrollingText` 同理（`widget.style` 测宽）；另核对同仓 `notes/video_note_composer.dart:693` 的 `_VideoNoteOverflowMarquee` 调用方传入的是 `textTheme.labelSmall`（有字体族，OK）。**处理批次**：Phase 5 收口（随 player_layout_widgets 一并处理）。
