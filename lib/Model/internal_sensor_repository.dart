// lib/Model/internal_sensor_repository.dart
import 'dart:async';

import 'package:sensors_plus/sensors_plus.dart';

import 'imu_sample.dart';

class InternalSensorRepository {
  final _imuController = StreamController<ImuSample>.broadcast();
  Stream<ImuSample> get imuStream => _imuController.stream;

  StreamSubscription? _accSub;
  StreamSubscription? _gyroSub;

  double _lastGx = 0.0;
  double _lastGy = 0.0;
  double _lastGz = 0.0;

  /// Startar lyssning på telefonens accelerometer + gyroskop
  void start() {
    // Gyro: uppdatera senaste vinkelhastigheter
    _gyroSub ??= gyroscopeEvents.listen((event) {
      _lastGx = event.x.toDouble();
      _lastGy = event.y.toDouble();
      _lastGz = event.z.toDouble();
    });

    // Acc: varje sample -> ImuSample + skickas ut på stream
    _accSub ??= accelerometerEvents.listen((event) {
      final sample = ImuSample(
        time: DateTime.now(),
        ax: event.x.toDouble(),
        ay: event.y.toDouble(),
        az: event.z.toDouble(),
        gx: _lastGx,
        gy: _lastGy,
        gz: _lastGz,
      );
      _imuController.add(sample);
    });
  }

  /// Stoppar lyssningen
  Future<void> stop() async {
    await _accSub?.cancel();
    await _gyroSub?.cancel();
    _accSub = null;
    _gyroSub = null;
  }

  Future<void> dispose() async {
    await stop();
    await _imuController.close();
  }
}
