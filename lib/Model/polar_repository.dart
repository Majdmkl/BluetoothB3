// lib/Model/polar_repository.dart
import 'dart:async';

import 'package:polar/polar.dart';

import 'polar_device.dart';
import 'log_message.dart';
import 'imu_sample.dart';

enum PolarConnectionState {
  disconnected,
  connecting,
  connected,
}

class PolarRepository {
  final Polar _polar = Polar();

  // ---- Streams ut mot ViewModels ----
  final _devicesController =
      StreamController<List<PolarDevice>>.broadcast();
  final _connectionStateController =
      StreamController<PolarConnectionState>.broadcast();
  final _logController =
      StreamController<LogMessage>.broadcast();

  // IMU–stream (ACC + GYRO) för MeasurementViewModel
  final _imuController =
      StreamController<ImuSample>.broadcast();

  Stream<List<PolarDevice>> get devicesStream =>
      _devicesController.stream;
  Stream<PolarConnectionState> get connectionStateStream =>
      _connectionStateController.stream;
  Stream<LogMessage> get logStream => _logController.stream;
  Stream<ImuSample> get imuStream => _imuController.stream;

  // ---- Interna subscriptions ----
  StreamSubscription? _scanSub;
  StreamSubscription? _connectingSub;
  StreamSubscription? _connectedSub;
  StreamSubscription? _disconnectedSub;
  StreamSubscription? _featureReadySub;
  StreamSubscription? _accSub;
  StreamSubscription? _gyroSub;

  String? _currentDeviceId;

  // senaste gyro-värden (används när vi packar ihop ImuSample)
  double _lastGx = 0.0;
  double _lastGy = 0.0;
  double _lastGz = 0.0;

  PolarRepository() {
    // Sätt upp callbacks från Polar-SDK:t
    _connectingSub = _polar.deviceConnecting.listen((event) {
      _connectionStateController
          .add(PolarConnectionState.connecting);
      _log('Connecting to device...');
    });

    _connectedSub = _polar.deviceConnected.listen((event) {
      _connectionStateController
          .add(PolarConnectionState.connected);
      _log('Connected to ${event.deviceId}');
    });

    _disconnectedSub = _polar.deviceDisconnected.listen((event) {
      _connectionStateController
          .add(PolarConnectionState.disconnected);
      _log('Disconnected from ${event.info.deviceId}');
    });

    // När en SDK-feature är redo (t.ex. onlineStreaming) kan vi starta streaming
    _featureReadySub = _polar.sdkFeatureReady.listen((event) async {
      if (_currentDeviceId == null) return;
      if (event.identifier != _currentDeviceId) return;

      _log('SDK feature ready: ${event.feature}');
      if (event.feature == PolarSdkFeature.onlineStreaming) {
        await _startAccAndMaybeGyroStreaming(event.identifier);
      }
    });
  }

  void _log(String text) {
    _logController.add(LogMessage(text));
  }

  /// Starta scan efter Polar-enheter.
  /// Endast Polar-enheter returneras av `searchForDevice`,
  /// så vi uppfyller kravet att bara Polar visas.
  void startScan() {
    _log('Starting scan for Polar devices...');
    _scanSub?.cancel();

    final devices = <PolarDevice>[];

    _scanSub = _polar.searchForDevice().listen((info) {
      final device = PolarDevice(
        deviceId: info.deviceId,
        name: info.name ?? 'Polar device',
        rssi: info.rssi,
      );

      final already =
          devices.any((d) => d.deviceId == device.deviceId);
      if (!already) {
        devices.add(device);
        _devicesController.add(List.unmodifiable(devices));
        _log(
          'Found device: ${device.name} (${device.deviceId}), RSSI ${device.rssi}',
        );
      }
    }, onError: (error) {
      _log('Scan error: $error');
    });
  }

  void stopScan() {
    _log('Stopping scan');
    _scanSub?.cancel();
    _scanSub = null;
  }

  Future<void> connectToDevice(String deviceId) async {
    _currentDeviceId = deviceId;
    _log('Requesting connection to $deviceId');
    try {
      await _polar.connectToDevice(deviceId);
      // När anslutningen är klar och onlineStreaming är redo
      // triggas _featureReadySub och vi startar streaming där.
    } catch (e) {
      _log('Connection error: $e');
    }
  }

  Future<void> disconnect() async {
    final id = _currentDeviceId;
    if (id == null) return;

    _log('Disconnecting from $id');
    await _polar.disconnectFromDevice(id);
    _currentDeviceId = null;

    await _accSub?.cancel();
    await _gyroSub?.cancel();
    _accSub = null;
    _gyroSub = null;
  }

  /// Startar ACC + (om möjligt) GYRO streaming.
  /// ACC-samples + senaste gyro-värden packas ihop till ImuSample
  /// som MeasurementViewModel använder till algoritm 1 & 2.
  Future<void> _startAccAndMaybeGyroStreaming(
      String identifier) async {
    try {
      final availableTypes =
          await _polar.getAvailableOnlineStreamDataTypes(
              identifier);
      _log('Available online stream types: $availableTypes');

      // --- gyro först, så vi har aktuella gyro-värden när ACC kommer ---
      if (availableTypes.contains(PolarDataType.gyro)) {
        _log('Starting GYRO streaming...');
        _gyroSub = _polar
            .startGyroStreaming(identifier)
            .listen((gyroData) {
          for (final s in gyroData.samples) {
            _lastGx = s.x.toDouble();
            _lastGy = s.y.toDouble();
            _lastGz = s.z.toDouble();
          }
        }, onError: (error) {
          _log('GYRO streaming error: $error');
        });
      } else {
        _log('Gyro streaming is NOT available on this device');
      }

      // --- ACC streaming, här skickar vi ImuSample vidare ---
      if (availableTypes.contains(PolarDataType.acc)) {
        _log('Starting ACC streaming...');
        _accSub = _polar
            .startAccStreaming(identifier)
            .listen((accData) {
          for (final s in accData.samples) {
            final sample = ImuSample(
              time: DateTime.now(), // kan bytas till s.timeStamp om du vill
              ax: s.x.toDouble(),
              ay: s.y.toDouble(),
              az: s.z.toDouble(),
              gx: _lastGx,
              gy: _lastGy,
              gz: _lastGz,
            );
            _imuController.add(sample);
          }
        }, onError: (error) {
          _log('ACC streaming error: $error');
        });
      } else {
        _log('ACC streaming is NOT available on this device');
      }
    } catch (e) {
      _log('Error while starting streaming: $e');
    }
  }

  /// Städa upp alla streams när appen stängs
  Future<void> dispose() async {
    await _scanSub?.cancel();
    await _connectingSub?.cancel();
    await _connectedSub?.cancel();
    await _disconnectedSub?.cancel();
    await _featureReadySub?.cancel();
    await _accSub?.cancel();
    await _gyroSub?.cancel();

    await _devicesController.close();
    await _connectionStateController.close();
    await _logController.close();
    await _imuController.close();
  }
}
