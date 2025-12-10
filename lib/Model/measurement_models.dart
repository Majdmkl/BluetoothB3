enum SensorSource {
  phone,
  movesense,
}

class MeasurementSample {
  final int timestamp;          // t.ex. microsekunder eller millisekunder
  final double angleAccDeg;     // Algoritm 1 (EWMA på acc)
  final double angleFusionDeg;  // Algoritm 2 (komplementärfilter)

  MeasurementSample({
    required this.timestamp,
    required this.angleAccDeg,
    required this.angleFusionDeg,
  });
}
