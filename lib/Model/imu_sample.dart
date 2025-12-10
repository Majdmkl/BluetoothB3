class ImuSample {
  final DateTime time;
  final double ax, ay, az; // acceleration
  final double gx, gy, gz; // gyro

  ImuSample({
    required this.time,
    required this.ax,
    required this.ay,
    required this.az,
    required this.gx,
    required this.gy,
    required this.gz,
  });
}
