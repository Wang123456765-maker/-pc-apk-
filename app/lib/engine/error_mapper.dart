class ErrorMapper {
  static String toUserMessage(String stderrOrMessage, {required String site}) {
    final s = stderrOrMessage.toLowerCase();
    if (s.contains('sign in') ||
        s.contains('login') ||
        s.contains('cookie') ||
        s.contains('private video') ||
        s.contains('members only') ||
        s.contains('login required') ||
        s.contains('fresh cookies')) {
      if (site == 'douyin') {
        return '抖音需要有效 Cookie。请用浏览器登录抖音后导出 Netscape Cookie，在设置中导入再试';
      }
      return '需要登录或 Cookie 无效，请到设置中更新 Cookie 后重试';
    }
    if (s.contains('no space') || s.contains('errno 28')) {
      return '磁盘空间不足';
    }
    if (s.contains('network') ||
        s.contains('timed out') ||
        s.contains('urlopen') ||
        s.contains('connection')) {
      return '网络中断，请检查网络后重试';
    }
    if (site == 'douyin') {
      return '抖音解析失败。请确认：①粘贴含 v.douyin.com 的分享链接；②已导入抖音 Cookie；③可在设置检查并更新 yt-dlp';
    }
    if (site == 'kuaishou') {
      return '该平台暂不可用（解析失败），可稍后重试或升级 yt-dlp';
    }
    return '下载失败，请检查链接后重试';
  }
}
