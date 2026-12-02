/// The setting is deliberately not a global HttpClient hook. Only these
/// first-party API routes, as requested by compatible call sites, adopt it.
abstract final class BilibiliHttpUserAgent {
  static const _metadataPaths = {
    '/x/web-interface/view',
    '/x/web-interface/wbi/view',
    '/x/tag/archive/tags',
    '/x/web-interface/wbi/search/type',
    '/x/player/pagelist',
  };
  static const _ordinaryPlaybackPaths = {
    '/x/player/playurl',
    '/x/player/wbi/playurl',
  };

  static bool _isHttpsEndpoint(Uri uri) =>
      uri.scheme == 'https' &&
      (!uri.hasPort || uri.port == 443) &&
      uri.userInfo.isEmpty &&
      !uri.hasFragment;

  /// 公开元数据（详情/标签/搜索/分 P）请求可携带自定义 UA。
  static bool allowsMetadata(Uri uri) =>
      _isHttpsEndpoint(uri) &&
      (uri.host == 'api.bilibili.com' && _metadataPaths.contains(uri.path) ||
          uri.host == 's.search.bilibili.com' && uri.path == '/main/suggest');

  /// 普通播放地址请求可携带自定义 UA。
  static bool allowsPlayback(Uri uri) =>
      _isHttpsEndpoint(uri) &&
      uri.host == 'api.bilibili.com' &&
      _ordinaryPlaybackPaths.contains(uri.path);

  /// 仅这些已测试的普通清晰度档位使用兼容请求头；被排除的档位不一定付费或受保护。
  static bool allowsPlaybackQuality(int quality) =>
      quality == 16 || quality == 32 || quality == 64;
}
