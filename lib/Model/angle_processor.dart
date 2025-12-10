/*
import 'dart:math' as math;

import 'movesense_repository.dart';
import 'measurement_models.dart';

class AngleProcessor {
  // Filterparametrar (kan tweakas)
  final double ewmaAlpha;          // 0–1, t.ex. 0.1
  final double complementaryAlpha; // 0–1, t.ex. 0.98

  double _ewmaAngleDeg = 0.0;      // Algoritm 1
  double _gyroAngleDeg = 0.0;      // integrerad gyro-vinkel
  int? _lastGyroTimestamp;
  bool _initialized = false;

  AngleProcessor({
    this.ewmaAlpha = 0.1,
    this.complementaryAlpha = 0.98,
  });

  /// Uppdatera gyro-integralen (deg) när ett nytt gyropaket kommer.
  void updateGyro(GyroData g) {
    if (_lastGyroTimestamp != null) {
      final dtSec = (g.timestamp - _lastGyroTimestamp!) / 1000.0;
      // OBS: välj rätt axel beroende på hur sensorn sitter på armen.
      final double rateDegPerSec = g.y; // ex: rotation runt "fram/bak"-axel
      _gyroAngleDeg += rateDegPerSec * dtSec;
    }
    _lastGyroTimestamp = g.timestamp;
  }

  /// Uppdatera när en ny acc-sample kommer.
  /// Returnerar ett MeasurementSample (algoritm 1 & 2).
  MeasurementSample processAcc(AccData a) {
    final double accAngleDeg = _computeAccAngleDeg(a);

    if (!_initialized) {
      _ewmaAngleDeg = accAngleDeg;
      _gyroAngleDeg = accAngleDeg;
      _initialized = true;
    } else {
      _ewmaAngleDeg =
          ewmaAlpha * accAngleDeg + (1 - ewmaAlpha) * _ewmaAngleDeg;
    }

    final double fusionAngleDeg =
        complementaryAlpha * _ewmaAngleDeg + (1 - complementaryAlpha) * _gyroAngleDeg;

    return MeasurementSample(
      timestamp: a.timestamp,
      angleAccDeg: _ewmaAngleDeg,
      angleFusionDeg: fusionAngleDeg,
    );
  }

  /// Beräkna vinkel från acc (algoritm 1, innan EWMA).
  /// Här antar vi att Y/Z-planet beskriver abduktion; du kan ändra
  /// formeln om din montering är annorlunda.
  double _computeAccAngleDeg(AccData a) {
    final double angleRad = math.atan2(a.y, a.z);
    return angleRad * 180.0 / math.pi;
  }

  void reset() {
    _ewmaAngleDeg = 0.0;
    _gyroAngleDeg = 0.0;
    _lastGyroTimestamp = null;
    _initialized = false;
  }
}
*/
