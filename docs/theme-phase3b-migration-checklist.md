# Phase 3b 业务迁移清单（裸 MaterialApp → appTestApp）

> 基线：`684a341`（Phase 3a 完成后的 dev HEAD）。这份清单只登记**尚未迁移**的裸 `MaterialApp(`，迁移一批就在这里勾掉。

## 口径

- 扫描 `test/**/*.dart`，排除 `test/widget_test.dart`、`test/splash_screen_test.dart`、`test/support/**`。
- 统计 `(?<![A-Za-z0-9_])MaterialApp\s*\(` 的出现次数；**未引用 `appTestApp`** 的文件才计入（已换 `appTestApp` 的文件不再上榜）。
- 基线：**88 个文件，188 处**（另有 5 个文件在 Phase 3a 及更早已用上 `appTestApp`）。
- 用法：`appTestApp(home: ...)`，来自 `test/support/app_test_harness.dart`；带 `textScaler` / 字体 `builder` 的用例用 `builder:` 参数接原 lambda，`ThemeData(fontFamily: ...)` 改为在 `builder` 里 `Theme.of(context).copyWith(textTheme: ...apply(...))`。

## 按 feature 分组（88 文件 · 188 处）

### profile — 29 文件 / 57 处

- [x] `test/about_page_test.dart` (1)
- [ ] `test/account_data_pages_test.dart` (1)
- [ ] `test/android_permission_management_page_test.dart` (1)
- [ ] `test/app_favorite_import_test.dart` (1)
- [ ] `test/app_favorite_reorder_test.dart` (2)
- [ ] `test/app_favorites_backup_ui_test.dart` (4)
- [ ] `test/cache_management_custom_capacity_test.dart` (1)
- [ ] `test/cache_management_page_test.dart` (1)
- [ ] `test/double_tap_regions_test.dart` (2)
- [ ] `test/favorite_folder_edit_dialog_test.dart` (1)
- [ ] `test/following_groups_page_test.dart` (3)
- [ ] `test/fullscreen_settings_preview_test.dart` (1)
- [ ] `test/linux_platform_test.dart` (1)
- [ ] `test/official_web_login_help_test.dart` (1)
- [ ] `test/official_web_login_initialization_test.dart` (2)
- [ ] `test/offline_cache_location_dialog_test.dart` (2)
- [ ] `test/offline_course_section_test.dart` (2)
- [ ] `test/offline_group_cards_test.dart` (1)
- [ ] `test/offline_selection_test.dart` (1)
- [ ] `test/offline_videos_page_test.dart` (3)
- [x] `test/personalization_settings_page_test.dart` (14)
- [ ] `test/platform_services_test.dart` (2)
- [ ] `test/problem_diagnostics_page_test.dart` (3)
- [ ] `test/profile_collection_pages_test.dart` (1)
- [ ] `test/review_pr26_regression_test.dart` (1)
- [x] `test/settings_search_section_test.dart` (1)
- [x] `test/update_ignore_ui_test.dart` (1)
- [x] `test/wbi_playback_test.dart` (1)
- [ ] `test/windows_system_capabilities_page_test.dart` (1)

### shared — 11 文件 / 29 处

- [x] `test/app_text_scale_test.dart` (2) — profile, search
- [ ] `test/cache_review_probe_test.dart` (3) — common, profile
- [ ] `test/player_control_size_test.dart` (1) — player, profile
- [ ] `test/player_v18_visual_test.dart` (2) — notes, player
- [x] `test/refactor_r3_feedback_test.dart` (4) — player, profile
- [~] `test/refactor_ui_test.dart` (4→2) — player, profile：设置页与收藏夹两处已换 appTestApp，PlayerPage 两处留到 player 批
- [ ] `test/subscription_compact_ui_test.dart` (3) — player, subscriptions
- [ ] `test/subscription_release_test.dart` (7) — focus, profile, subscriptions
- [ ] `test/user_search_test.dart` (1) — profile, search
- [ ] `test/v151_theme_and_surface_test.dart` (1) — player, profile
- [ ] `test/watch_history_page_test.dart` (1) — common, profile

### player — 14 文件 / 29 处

- [ ] `test/clipboard_player_return_test.dart` (1)
- [ ] `test/fullscreen_video_transform_test.dart` (1)
- [ ] `test/mobile_video_transform_player_test.dart` (1)
- [ ] `test/player_action_feedback_test.dart` (4)
- [ ] `test/player_feedback_layout_test.dart` (5)
- [ ] `test/player_note_flags_test.dart` (2)
- [ ] `test/player_note_tile_layout_test.dart` (1)
- [ ] `test/player_subtitle_caption_test.dart` (2)
- [ ] `test/player_subtitle_export_test.dart` (1)
- [ ] `test/player_tap_gesture_test.dart` (1)
- [ ] `test/player_v18_gestures_test.dart` (6)
- [ ] `test/review_pr24_regression_test.dart` (2)
- [ ] `test/subtitle_request_provenance_test.dart` (1)
- [ ] `test/subtitle_source_test.dart` (1)

### subscriptions — 5 文件 / 18 处

- [ ] `test/native_subscription_background_test.dart` (2)
- [ ] `test/subscription_history_page_test.dart` (3)
- [ ] `test/subscription_performance_probe_test.dart` (1)
- [ ] `test/subscription_timeline_components_test.dart` (1)
- [ ] `test/subscription_updates_page_test.dart` (11)

### focus — 11 文件 / 16 处

- [ ] `test/course_cache_core_test.dart` (1)
- [ ] `test/focus_completion_dialog_test.dart` (1)
- [ ] `test/focus_interruption_dialog_test.dart` (1)
- [ ] `test/focus_reminder_background_guide_test.dart` (1)
- [ ] `test/focus_ruler_share_cards_test.dart` (1)
- [ ] `test/focus_share_card_test.dart` (2)
- [ ] `test/focus_statistics_page_test.dart` (3)
- [ ] `test/home_favorite_source_dialog_test.dart` (1)
- [ ] `test/home_subscription_onboarding_backport_test.dart` (1)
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

## 组件盘点（684a341 基线，`lib/` 排除 `lib/theme/`、`lib/core/theme/`）

| 组件 | 处数 | 文件数 |
| --- | ---: | ---: |
| `AppBar(` | 45 | 41 |
| `Card(` | 65 | 31 |
| `showDialog` | 96 | 50 |
| `AlertDialog(` | 80 | 45 |
| `SimpleDialog(` | 7 | 7 |
| `showModalBottomSheet` | 17 | 13 |
| `showGeneralDialog` | 1 | 1 |

样板 commit 之后（comment-stripped 同口径）：`Card(` 61/30、`showDialog` 91/49、`AlertDialog(` 76/43、`SimpleDialog(` 6/6；`AppBar(`、`showModalBottomSheet`、`showGeneralDialog` 未变。

### Card 自带 `shape: RoundedRectangleBorder` 的 2 处

- `lib/features/notes/video_note_list_tile.dart:144` — `Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: ...))`，选中态边框来自 `colors.primary`。
- `lib/features/profile/favorite_folder_card.dart:45` — `Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)))`。

这两处换 `AppCard` 时须保留 `borderRadius` / `side` 语义（`AppCard` 默认 `radii.card` = 22，选中边框需另给 `borderRadius`/外包一层）。

## 迁移状态（每次提交后更新）

- 样板 commit（设置页一班）：9 个文件 30 处从 88 清单中划掉，另 1 处 `test/tablet_layout_test.dart` 第 126 行（该文件 Phase 3a 已用 appTestApp，不在 88 清单内）。
  - 已划掉：`about_page_test`(1)、`app_text_scale_test`(2)、`personalization_settings_page_test`(14)、`refactor_r3_feedback_test`(4)、`refactor_ui_test`(4)、`settings_search_section_test`(1)、`tablet_layout_preferences_test`(2)、`update_ignore_ui_test`(1)、`wbi_playback_test`(1)。
  - `refactor_ui_test` 仍留 2 处（PlayerPage 的两处，属后续 player 批）；`tablet_layout_test` 仍留 5 处。
- 剩余：79 个文件 / 158 处。
