import '../models/format_option.dart';

class FormatMapper {
  /// YouTube/Bilibili-style separate A/V streams.
  static List<FormatOption> fromHeightHints(Set<int> heights) {
    final list = <FormatOption>[
      const FormatOption(id: 'best', label: '最好', formatSelector: 'bv*+ba/b'),
    ];
    for (final h in [1080, 720, 480]) {
      if (heights.contains(h) || h == 1080 || h == 720) {
        list.add(FormatOption(
          id: '${h}p',
          label: '${h}p',
          formatSelector: 'bv*[height<=$h]+ba/b[height<=$h]',
        ));
      }
    }
    final seen = <String>{};
    final dedup = <FormatOption>[];
    for (final o in list) {
      if (seen.add(o.id)) dedup.add(o);
    }
    dedup.add(
      const FormatOption(id: 'audio', label: '仅音频', formatSelector: 'ba/b'),
    );
    return dedup;
  }

  /// Douyin usually serves a single progressive file — avoid bv*+ba.
  static List<FormatOption> douyinOptions() {
    return const [
      FormatOption(id: 'best', label: '最好', formatSelector: 'b'),
      FormatOption(id: '720p', label: '720p 优先', formatSelector: 'b[height<=720]/b'),
      FormatOption(id: 'audio', label: '仅音频', formatSelector: 'ba/b'),
    ];
  }

  static List<FormatOption> defaultOptions() => fromHeightHints({1080, 720});

  static List<FormatOption> optionsForSite(String site, {Set<int>? heights}) {
    if (site == 'douyin') return douyinOptions();
    if (heights == null || heights.isEmpty) return defaultOptions();
    return fromHeightHints(heights);
  }

  static String selectorFor({
    required String site,
    required String formatId,
  }) {
    final options = optionsForSite(site);
    final matched = options.where((o) => o.id == formatId);
    if (matched.isNotEmpty) return matched.first.formatSelector;
    return site == 'douyin' ? 'b' : 'bv*+ba/b';
  }
}
