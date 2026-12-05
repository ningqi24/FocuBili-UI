import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 定义应用行为偏好使用的可替换存储读取器，便于单元测试使用内存配置。
typedef AppBehaviorPreferencesLoader = Future<SharedPreferences> Function();

/// 统一管理账号写入、搜索记录和观看记录等全局行为开关。
class AppBehaviorPreferencesService {
  /// Notifies open pages after preferences have been successfully persisted.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// 创建行为偏好服务；未传入读取器时使用设备上的 SharedPreferences。
  AppBehaviorPreferencesService({
    AppBehaviorPreferencesLoader? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  static const String _accountReadOnlyKey = 'app_behavior.account_read_only';
  static const String _searchHistoryEnabledKey =
      'app_behavior.search_history_enabled';
  static const String _watchHistoryEnabledKey =
      'app_behavior.watch_history_enabled';
  static const String _wbiSigningEnabledKey =
      'app_behavior.wbi_signing_enabled';

  /// 笔记 Markdown 显示偏好键；统一导出/迁移按此键识别。
  static const String noteMarkdownEnabledKey =
      'app_behavior.note_markdown_enabled';

  /// 学习清单已完成记录的自动清理策略；0 表示不清理。
  static const String learningCompletedRetentionDaysKey =
      'app_behavior.learning_completed_retention_days';
  static const int defaultLearningCompletedRetentionDays = 14;
  static const List<int> learningCompletedRetentionDayOptions = <int>[
    0,
    3,
    7,
    14,
    30,
  ];

  /// 检查保留天数是否属于设置页支持的选项。
  static bool isValidLearningCompletedRetentionDays(int days) =>
      learningCompletedRetentionDayOptions.contains(days);

  /// 将保留天数显示为设置页使用的文字。
  static String learningCompletedRetentionLabel(int days) =>
      days == 0 ? '不清理' : '$days 天后清理';

  /// 液态玻璃底栏开关的存储键，主框架和设置页共用同一键读取当前风格。
  static const String liquidGlassBottomBarKey =
      'app_behavior.liquid_glass_bottom_bar';

  /// 启动预热阶段读到的底栏风格；主框架首帧据此直接渲染，避免先闪一下经典底栏。
  static bool? _cachedLiquidGlassBottomBar;

  /// 已预热的底栏风格；尚未读取（例如测试直接构建主框架）时为 null。
  static bool? get cachedLiquidGlassBottomBar => _cachedLiquidGlassBottomBar;

  final AppBehaviorPreferencesLoader _preferencesLoader;

  /// 读取账号只读开关；没有旧配置或读取失败时默认开启以保护账号。
  Future<bool> loadAccountReadOnly() async {
    return _loadBool(_accountReadOnlyKey, defaultValue: true);
  }

  /// 保存账号只读开关，并返回底层存储是否写入成功。
  Future<bool> saveAccountReadOnly(bool enabled) async {
    return _saveBool(_accountReadOnlyKey, enabled);
  }

  /// 读取搜索记录开关；旧版本没有配置时默认继续记录。
  Future<bool> loadSearchHistoryEnabled() async {
    return _loadBool(_searchHistoryEnabledKey, defaultValue: true);
  }

  /// 保存是否允许新增本机搜索记录。
  Future<bool> saveSearchHistoryEnabled(bool enabled) async {
    return _saveBool(_searchHistoryEnabledKey, enabled);
  }

  /// 读取观看记录开关；旧版本没有配置时默认继续记录。
  Future<bool> loadWatchHistoryEnabled() async {
    return _loadBool(_watchHistoryEnabledKey, defaultValue: true);
  }

  /// 保存是否允许新增本机观看记录。
  Future<bool> saveWatchHistoryEnabled(bool enabled) async {
    return _saveBool(_watchHistoryEnabledKey, enabled);
  }

  /// 读取播放请求签名开关；新安装、旧配置及读取失败时都默认关闭。
  Future<bool> loadWbiSigningEnabled() =>
      _loadBool(_wbiSigningEnabledKey, defaultValue: false);

  /// 保存播放请求签名开关，写入失败时让设置页恢复原值。
  Future<bool> saveWbiSigningEnabled(bool enabled) =>
      _saveBool(_wbiSigningEnabledKey, enabled);

  /// 已有笔记也默认按纯文本显示，直到用户主动启用 Markdown。
  Future<bool> loadNoteMarkdownEnabled() =>
      _loadBool(noteMarkdownEnabledKey, defaultValue: false);

  /// 只保存正文显示偏好，不改动任何笔记。
  Future<bool> saveNoteMarkdownEnabled(bool enabled) =>
      _saveBool(noteMarkdownEnabledKey, enabled);

  /// 读取已完成记录保留天数；非法或缺失时用默认值，读取失败返回 null。
  Future<int?> tryLoadLearningCompletedRetentionDays() async {
    try {
      final preferences = await _preferencesLoader();
      final Object? days = preferences.get(learningCompletedRetentionDaysKey);
      return days is int && isValidLearningCompletedRetentionDays(days)
          ? days
          : defaultLearningCompletedRetentionDays;
    } catch (_) {
      return null;
    }
  }

  /// 保存保留天数并通知设置页；非法值直接拒绝。
  Future<void> saveLearningCompletedRetentionDays(int days) {
    if (!isValidLearningCompletedRetentionDays(days)) {
      return Future<void>.error(ArgumentError.value(days, 'days'));
    }
    return _serializedRetentionWrite(() async {
      final preferences = await _preferencesLoader();
      if (!await preferences.setInt(learningCompletedRetentionDaysKey, days)) {
        throw StateError('无法保存学习清单自动清理设置');
      }
      changes.value++;
    });
  }

  /// 串行化保留策略写入，避免并发写覆盖。
  static Future<void> _retentionWriteQueue = Future<void>.value();
  static Future<void> _serializedRetentionWrite(
    Future<void> Function() action,
  ) {
    final Future<void> next = _retentionWriteQueue.then((_) => action());
    _retentionWriteQueue = next.catchError((Object _) {});
    return next;
  }

  /// 读取底栏风格开关；没有旧配置或读取失败时默认启用液态玻璃底栏。
  Future<bool> loadLiquidGlassBottomBar() async {
    final bool enabled = await _loadBool(
      liquidGlassBottomBarKey,
      defaultValue: true,
    );
    _cachedLiquidGlassBottomBar = enabled;
    return enabled;
  }

  /// 保存底栏风格开关；写入成功后通知主框架立即切换底栏样式。
  Future<bool> saveLiquidGlassBottomBar(bool enabled) async {
    final bool saved = await _saveBool(liquidGlassBottomBarKey, enabled);
    if (saved) {
      _cachedLiquidGlassBottomBar = enabled;
    }
    return saved;
  }

  /// 从本机读取布尔偏好；存储不可用时使用调用方指定的安全默认值。
  Future<bool> _loadBool(String key, {required bool defaultValue}) async {
    try {
      final SharedPreferences preferences = await _preferencesLoader();
      return preferences.getBool(key) ?? defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  /// 向本机写入布尔偏好；存储异常时返回失败而不让设置页崩溃。
  Future<bool> _saveBool(String key, bool value) async {
    try {
      final SharedPreferences preferences = await _preferencesLoader();
      final saved = await preferences.setBool(key, value);
      if (saved) changes.value++;
      return saved;
    } catch (_) {
      return false;
    }
  }
}
