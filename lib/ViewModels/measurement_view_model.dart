// lib/ViewModels/measurement_view_model.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:fl_chart/fl_chart.dart';

import '../Model/imu_sample.dart';
import '../Model/angle_sample.dart';
import '../Model/polar_repository.dart';
import '../Model/internal_sensor_repository.dart';

class MeasurementViewModel extends ChangeNotifier {
  final PolarRepository polarRepository;
  final InternalSensorRepository internalRepository;

  MeasurementViewModel({
    required this.polarRepository,
    required this.internalRepository,
  });

  // Om du vill kan du ha ett väldigt högt maxSamples bara för säkerhets skull,
  // men vi använder det inte längre för att trimma.
  static const int maxSamples = 10000;

  final List<AngleSample> _samples = [];
  StreamSubscription<ImuSample>? _imuSub;

  bool _isRecording = false;
  bool _usePolar = false; // vilken sensor används nu?

  // Algoritm 1: EWMA
  double _alphaEwma = 0.3;

  // Algoritm 2: sensorfusion
  double _alphaComplementary = 0.02;

  double? _prevEwma;
  double? _prevFusedAngle;
  DateTime? _prevTime;

  bool get isRecording => _isRecording;
  bool get usePolar => _usePolar;

  List<AngleSample> get samples => List.unmodifiable(_samples);

  double? get latestRaw =>
      _samples.isNotEmpty ? _samples.last.angleRaw : null;
  double? get latestAlgo1 =>
      _samples.isNotEmpty ? _samples.last.algo1 : null;
  double? get latestAlgo2 =>
      _samples.isNotEmpty ? _samples.last.algo2 : null;

  String get title =>
      _usePolar ? 'Measurement – Polar sensor' : 'Measurement – Phone sensors';

  /// Starta inspelning (kan anropas från var som helst i appen)
  void start({required bool usePolar}) {
    if (_isRecording) return;

    _isRecording = true;
    _usePolar = usePolar;

    _samples.clear();
    _prevEwma = null;
    _prevFusedAngle = null;
    _prevTime = null;

    if (_usePolar) {
      _imuSub = polarRepository.imuStream.listen(_onImuSample);
    } else {
      internalRepository.start();
      _imuSub = internalRepository.imuStream.listen(_onImuSample);
    }

    notifyListeners();
  }

  /// Stoppa inspelning (t.ex. via knapp på Home-sidan)
  void stop() {
    if (!_isRecording) return;

    _isRecording = false;
    _imuSub?.cancel();
    _imuSub = null;

    if (!_usePolar) {
      internalRepository.stop();
    }

    notifyListeners();
  }

  void _onImuSample(ImuSample s) {
    if (!_isRecording) return;

    final angleAcc = _angleFromAcc(s.ax, s.ay, s.az);
    final algo1 = _ewma(angleAcc);
    final algo2 = _complementary(angleAcc, s);

    final sample = AngleSample(
      time: s.time,
      angleRaw: angleAcc,
      algo1: algo1,
      algo2: algo2,
    );

    _samples.add(sample);

    // OBS: ingen removeRange längre – vi sparar hela inspelningen
    // Om du vill vara super-säker kan du lägga in en mycket hög gräns:
    // if (_samples.length > maxSamples) {
    //   _samples.removeAt(0);
    // }

    notifyListeners();
  }

  // --------- vinkel från acc (vektorgeometri) ---------
  double _angleFromAcc(double ax, double ay, double az) {
    final g = math.sqrt(ax * ax + ay * ay + az * az);
    if (g == 0) return 0.0;

    // vinkel mellan gravitation och telefonens y-axel
    var cosTheta = ay / g;
    cosTheta = cosTheta.clamp(-1.0, 1.0);

    final thetaRad = math.acos(cosTheta);
    final thetaDeg = thetaRad * 180.0 / math.pi; // 180° = arm ned, 90° = horis

    // mappa: arm ned -> 0°, axelhöjd -> ~90°, över axelhöjd -> >90°
    final alpha = 180.0 - thetaDeg;

    return alpha;
  }

  // --------- Algoritm 1: EWMA ---------
  double _ewma(double angleAcc) {
    final prev = _prevEwma ?? angleAcc;
    final y = _alphaEwma * angleAcc + (1 - _alphaEwma) * prev;
    _prevEwma = y;
    return y;
  }

  // --------- Algoritm 2: sensorfusion ---------
  double _complementary(double angleAcc, ImuSample s) {
    final now = s.time;
    final lastTime = _prevTime ?? now;
    final dt = now.difference(lastTime).inMilliseconds / 1000.0;
    _prevTime = now;

    final prevAngle = _prevFusedAngle ?? angleAcc;

    final gyroRate = s.gx;
    final gyroAngle = prevAngle + gyroRate * dt;

    final x1 = angleAcc;   // acc-vinkel
    final x2 = gyroAngle;  // gyro-integrerad vinkel
    final y =
        _alphaComplementary * x1 + (1 - _alphaComplementary) * x2;

    _prevFusedAngle = y;
    return y;
  }

  // --------- Data till grafen ---------
  List<FlSpot> get rawSpots => _spots((s) => s.angleRaw);
  List<FlSpot> get algo1Spots => _spots((s) => s.algo1);
  List<FlSpot> get algo2Spots => _spots((s) => s.algo2);

  List<FlSpot> _spots(double Function(AngleSample) selector) {
    return _samples.asMap().entries.map((entry) {
      final x = entry.key.toDouble(); // index som "tid"
      final y = selector(entry.value);
      return FlSpot(x, y);
    }).toList();
  }

  String buildCsv() {
    final buffer = StringBuffer();
    buffer.writeln('time,angle_raw,algo1,algo2');
    for (final s in _samples) {
      buffer.writeln(
        '${s.time.toIso8601String()},${s.angleRaw},${s.algo1},${s.algo2}',
      );
    }
    return buffer.toString();
  }

  @override
  void dispose() {
    _imuSub?.cancel();
    super.dispose();
  }
}
