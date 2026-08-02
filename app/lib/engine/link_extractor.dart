/// Extracts a downloadable URL from raw paste text (e.g. Douyin share cards).
class LinkExtractor {
  static final _urlRe = RegExp(
    r'https?://[^\s<>"\]]+',
    caseSensitive: false,
  );

  /// Returns the first http(s) URL found, trimming trailing punctuation.
  static String? extract(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    if (_isBareUrl(text)) return _trimTrailing(text);

    final match = _urlRe.firstMatch(text);
    if (match == null) return null;
    return _trimTrailing(match.group(0)!);
  }

  static bool _isBareUrl(String text) {
    final uri = Uri.tryParse(text);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        !text.contains(RegExp(r'\s'));
  }

  static String _trimTrailing(String url) {
    return url.replaceFirst(RegExp(r'[)，。,.!！?？;；、]+$'), '');
  }
}
