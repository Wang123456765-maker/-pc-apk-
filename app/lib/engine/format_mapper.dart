import '../models/format_option.dart';

class FormatMapper {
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
    dedup.add(const FormatOption(id: 'audio', label: '仅音频', formatSelector: 'ba/b'));
    return dedup;
  }

  static List<FormatOption> defaultOptions() => fromHeightHints({1080, 720});
}
