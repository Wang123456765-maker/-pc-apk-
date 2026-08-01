import 'format_option.dart';

class ParseResult {
  const ParseResult({
    required this.title,
    required this.options,
    this.hasSubtitles = false,
    this.hasThumbnail = false,
  });

  final String title;
  final List<FormatOption> options;
  final bool hasSubtitles;
  final bool hasThumbnail;
}
