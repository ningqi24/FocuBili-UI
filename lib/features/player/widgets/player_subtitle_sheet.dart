import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/playback_preferences.dart';
import '../../../models/player_overlay_data.dart';
import '../../../core/theme/app_text_scale.dart';
import '../../../services/local_export_service.dart';
import '../../../services/subtitle_export_service.dart';
import '../../../core/ui/ui.dart';

/// 在同一个面板选择字幕、刷新失败请求与预览字号，不把网络失败藏在短提示里。
class PlayerSubtitleSheet extends StatefulWidget {
  /// 只接收当前视频的安全轨道描述及回调，不持有字幕地址或账号资料。
  const PlayerSubtitleSheet({
    super.key,
    required this.videoLabel,
    required this.offValue,
    required this.fontSize,
    required this.isCurrentVideo,
    required this.reloadTracks,
    required this.onPreviewFontSize,
    required this.onCommitFontSize,
    this.diagnosticReport,
    this.initialResult,
    this.selectedTrackId,
    this.loadCues,
    this.exportService = const LocalExportService(),
  });

  final String videoLabel;
  final String offValue;
  final double fontSize;
  final String? selectedTrackId;
  final SubtitleTrackLoadResult? initialResult;
  final bool Function() isCurrentVideo;
  final Future<SubtitleTrackLoadResult> Function() reloadTracks;
  final ValueChanged<double> onPreviewFontSize;
  final Future<double> Function(double) onCommitFontSize;
  final String Function()? diagnosticReport;

  /// 为指定字幕轨加载完整时间轴；为空时面板不显示导出入口。
  final Future<SubtitleCueLoadResult> Function(SubtitleTrack track)? loadCues;

  /// 用户主动选择的另存目标；不接触账号或网络。
  final LocalExportService exportService;

  /// 创建管理面板读取状态和实时字号预览的状态对象。
  @override
  State<PlayerSubtitleSheet> createState() => _PlayerSubtitleSheetState();
}

class _PlayerSubtitleSheetState extends State<PlayerSubtitleSheet> {
  SubtitleTrackLoadResult? _result;
  late double _fontSize;
  bool _loading = false;
  bool _exporting = false;
  String? _warning;
  int _fontRevision = 0;

  /// 优先显示当前分 P 已成功获取的列表，没有有效缓存时才开始读取。
  @override
  void initState() {
    super.initState();
    _fontSize = PlaybackPreferences.normalizeSubtitleFontSize(widget.fontSize);
    _result = widget.initialResult;
    if (_result == null) unawaited(_refresh());
  }

  /// 刷新失败保留当前视频已读取的轨道；视频身份变化时立即撤下旧列表。
  Future<void> _refresh() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _warning = null;
    });
    SubtitleTrackLoadResult next;
    try {
      next = await widget.reloadTracks();
    } catch (_) {
      next = const SubtitleTrackLoadResult.unavailable();
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (!widget.isCurrentVideo()) {
        _result = const SubtitleTrackLoadResult.unavailable(
          message: '视频已切换，请重新打开字幕设置。',
        );
      } else if (next.status == SubtitleLoadStatus.unavailable &&
          _result?.status == SubtitleLoadStatus.available) {
        _warning = '刷新未成功，仍保留已读取的字幕。可稍后重试。';
      } else {
        _result = next;
      }
    });
  }

  /// 每次滑动立即预览，保存仅在松手时执行，避免逐帧写入存储。
  void _previewFontSize(double value) {
    final size = PlaybackPreferences.normalizeSubtitleFontSize(value);
    setState(() {
      _fontSize = size;
      _fontRevision++;
    });
    widget.onPreviewFontSize(size);
  }

  /// 保存完成后同步最终字号，迟到的旧保存不能覆盖新的拖动预览。
  Future<void> _commitFontSize(double value) async {
    final revision = _fontRevision;
    final saved = await widget.onCommitFontSize(value);
    if (mounted && revision == _fontRevision) {
      setState(() => _fontSize = saved);
    }
  }

  /// 恢复原有的 16 号字幕并立即保存。
  /// 导出所选字幕轨的完整时间轴；只在用户点选后读取条目并另存。
  Future<void> _exportCues(
    SubtitleTrack track,
    SubtitleExportFormat format,
  ) async {
    if (_exporting || !widget.isCurrentVideo()) return;
    setState(() => _exporting = true);
    try {
      final cueResult = await widget.loadCues!(track);
      if (!mounted || !widget.isCurrentVideo()) return;
      if (cueResult.status != SubtitleLoadStatus.available ||
          cueResult.cues.isEmpty) {
        _showNotice(cueResult.message);
        return;
      }
      final package = const SubtitleExportService().buildPackage(
        cues: cueResult.cues,
        format: format,
        videoLabel: widget.videoLabel,
        trackLabel: track.label,
      );
      final path = await widget.exportService.save(
        fileName: package.fileName,
        bytes: package.bytes,
        dialogTitle: '保存已有字幕',
      );
      if (mounted && path != null) {
        _showNotice('已导出 ${package.cueCount} 条字幕（完整时间轴）。');
      }
    } catch (error) {
      if (mounted) {
        _showNotice(
          error is LocalExportException ? error.message : '字幕文件生成失败，请稍后重试。',
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _resetFontSize() {
    _previewFontSize(PlaybackPreferences.defaultSubtitleFontSize);
    unawaited(_commitFontSize(_fontSize));
  }

  /// 只提交仍属于当前视频的选择，防止旧面板操作影响后来打开的视频。
  void _chooseTrack(String id) {
    if (!widget.isCurrentVideo()) {
      setState(() {
        _warning = null;
        _result = const SubtitleTrackLoadResult.unavailable(
          message: '视频已切换，请重新打开字幕设置。',
        );
      });
      return;
    }
    Navigator.of(context).pop(id);
  }

  /// 固定标题、刷新与关闭入口，字号预览和长语言列表在受限区域内滚动。
  @override
  Widget build(BuildContext context) {
    final result = _result;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: Column(
          key: const Key('subtitle-settings-sheet'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '字幕',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const Key('refresh-subtitle-tracks'),
                    tooltip: '刷新字幕列表',
                    onPressed: _loading ? null : _refresh,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  IconButton(
                    tooltip: '关闭字幕设置',
                    // 关闭面板不改变已选中的字幕或播放器状态。
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          widget.videoLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          const Expanded(child: Text('字幕字号')),
                          Text(
                            '${_fontSize.round()}',
                            key: const Key('subtitle-font-size-value'),
                          ),
                          TextButton(
                            onPressed: _resetFontSize,
                            child: const Text('默认'),
                          ),
                        ],
                      ),
                    ),
                    Slider(
                      key: const Key('subtitle-font-size-slider'),
                      value: _fontSize,
                      min: PlaybackPreferences.minSubtitleFontSize,
                      max: PlaybackPreferences.maxSubtitleFontSize,
                      divisions: 24,
                      label: '${_fontSize.round()}',
                      onChanged: _previewFontSize,
                      onChangeEnd: _commitFontSize,
                    ),
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppMediaPalette.badge,
                        borderRadius: context.tokens.radii.controlSmall,
                      ),
                      child: Text(
                        '这是字幕预览',
                        textScaler: AppTextScaleScope.subtitleScalerOf(context),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppMediaPalette.onMedia,
                          fontSize: _fontSize,
                          height: 1.28,
                        ),
                      ),
                    ),
                    if (_loading) const LinearProgressIndicator(),
                    if (_warning != null ||
                        (result != null &&
                            result.status != SubtitleLoadStatus.available))
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Text(_warning ?? result!.message),
                      ),
                    ListTile(
                      leading: const Icon(Icons.subtitles_off_rounded),
                      title: const Text('关闭字幕'),
                      trailing: widget.selectedTrackId == null
                          ? const Icon(Icons.check_rounded)
                          : null,
                      // 关闭只撤销当前视频的字幕显示。
                      onTap: () => _chooseTrack(widget.offValue),
                    ),
                    for (final track
                        in result?.tracks ?? const <SubtitleTrack>[])
                      ListTile(
                        enabled: !track.isLocked,
                        leading: Icon(
                          track.isLocked
                              ? Icons.lock_outline_rounded
                              : Icons.subtitles_rounded,
                        ),
                        title: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(track.label),
                            if (track.isAi)
                              Semantics(
                                label: 'AI 自动字幕',
                                excludeSemantics: true,
                                child: Container(
                                  key: ValueKey('subtitle-ai-${track.id}'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.secondaryContainer,
                                    borderRadius: context.tokens.radii.micro,
                                  ),
                                  child: Text(
                                    'AI',
                                    style: TextStyle(
                                      fontSize:
                                          context.tokens.sizes.playerCaption,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: track.language.isEmpty
                            ? null
                            : Text(track.language),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (widget.selectedTrackId == track.id)
                              const Icon(Icons.check_rounded),
                            // 仅在调用方提供条目加载能力时显示导出入口。
                            if (widget.loadCues != null && !track.isLocked)
                              PopupMenuButton<SubtitleExportFormat>(
                                key: ValueKey('export-subtitle-${track.id}'),
                                tooltip: '导出字幕时间轴',
                                enabled: !_exporting && widget.isCurrentVideo(),
                                onSelected: (format) =>
                                    _exportCues(track, format),
                                itemBuilder: (context) =>
                                    const <
                                      PopupMenuEntry<SubtitleExportFormat>
                                    >[
                                      PopupMenuItem<SubtitleExportFormat>(
                                        value: SubtitleExportFormat.srt,
                                        child: Text('导出 SRT'),
                                      ),
                                      PopupMenuItem<SubtitleExportFormat>(
                                        value: SubtitleExportFormat.text,
                                        child: Text('导出文本（含时间轴）'),
                                      ),
                                    ],
                                icon: _exporting
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.download_rounded,
                                        size: 20,
                                      ),
                              ),
                          ],
                        ),
                        // 将稳定轨道编号交回播放器，地址和读取流程仍由服务掌管。
                        onTap: track.isLocked
                            ? null
                            : () => _chooseTrack(track.id),
                      ),
                    if (widget.diagnosticReport != null)
                      ExpansionTile(
                        title: const Text('字幕来源诊断'),
                        subtitle: const Text('仅标识与哈希，不含正文或登录信息'),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: SelectableText(
                              widget.diagnosticReport!(),
                              style: TextStyle(
                                fontSize: context.tokens.sizes.playerCaption,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            key: const Key('copy-subtitle-diagnostics'),
                            icon: const Icon(Icons.copy_rounded),
                            label: const Text('复制字幕诊断'),
                            onPressed: () => Clipboard.setData(
                              ClipboardData(text: widget.diagnosticReport!()),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
