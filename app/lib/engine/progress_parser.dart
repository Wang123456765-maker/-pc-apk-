class ProgressUpdate {
  const ProgressUpdate({required this.percent, this.speed, this.eta});
  final double percent;
  final String? speed;
  final String? eta;
}

class ProgressParser {
  static final _re = RegExp(
    r'\[download\]\s+(\d+(?:\.\d+)?)%.*?at\s+(\S+)\s+ETA\s+(\S+)',
  );

  static ProgressUpdate? parse(String line) {
    final m = _re.firstMatch(line);
    if (m == null) return null;
    return ProgressUpdate(
      percent: double.parse(m.group(1)!),
      speed: m.group(2),
      eta: m.group(3),
    );
  }
}
