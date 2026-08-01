class ErrorMapper {
  static String toUserMessage(String stderrOrMessage, {required String site}) {
    final s = stderrOrMessage.toLowerCase();
    if (s.contains('sign in') ||
        s.contains('login') ||
        s.contains('cookie') ||
        s.contains('private video') ||
        s.contains('members only')) {
      return '需要登录或 Cookie 无效，请到设置中更新 Cookie 后重试';
    }
    if (site == 'douyin' || site == 'kuaishou') {
      return '该平台暂不可用（解析失败），可稍后重试或升级 yt-dlp';
    }
    if (s.contains('no space') || s.contains('errno 28')) {
      return '磁盘空间不足';
    }
    if (s.contains('network') ||
        s.contains('timed out') ||
        s.contains('urlopen')) {
      return '网络中断，请检查网络后重试';
    }
    return '下载失败，请检查链接后重试';
  }
}
