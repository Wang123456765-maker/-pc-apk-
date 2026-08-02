class SiteDetector {
  static String detect(String url) {
    final u = url.toLowerCase();
    if (u.contains('bilibili.com') || u.contains('b23.tv')) return 'bilibili';
    if (u.contains('youtube.com') || u.contains('youtu.be')) return 'youtube';
    // Douyin share short links + web pages
    if (u.contains('douyin.com') ||
        u.contains('iesdouyin.com') ||
        u.contains('v.douyin.com') ||
        u.contains('www.douyin.com')) {
      return 'douyin';
    }
    if (u.contains('kuaishou.com') || u.contains('gifshow.com')) {
      return 'kuaishou';
    }
    return 'other';
  }

  static bool isValidUrl(String raw) {
    final uri = Uri.tryParse(raw.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  static bool isDouyin(String urlOrSite) {
    final s = urlOrSite.toLowerCase();
    return s == 'douyin' || detect(s) == 'douyin' || s.contains('douyin');
  }
}
