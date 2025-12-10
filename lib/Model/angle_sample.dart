class AngleSample {
  final DateTime time;
  final double angleRaw;  // vinkel direkt från acc
  final double algo1;     // EWMA
  final double algo2;     // sensorfusion

  AngleSample({
    required this.time,
    required this.angleRaw,
    required this.algo1,
    required this.algo2,
  });
}
