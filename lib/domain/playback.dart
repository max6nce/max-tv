/// Two retries per interruption. A stable interval restores the retry budget.
class Recovery {
  static const delays = [Duration(seconds: 1), Duration(seconds: 2)];
  int _used = 0;
  int get attempts => _used;
  Duration? next() => _used < delays.length ? delays[_used++] : null;
  void reset() => _used = 0;
}

String timecode(Duration duration) {
  String two(int value) => value.toString().padLeft(2, '0');
  return [
    if (duration.inHours > 0) duration.inHours.toString(),
    two(duration.inMinutes.remainder(60)),
    two(duration.inSeconds.remainder(60)),
  ].join(':');
}
