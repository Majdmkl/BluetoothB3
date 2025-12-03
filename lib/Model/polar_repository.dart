// lib/Model/polar_repository.dart
import 'dart:async';

import 'package:polar/polar.dart';
import 'polar_device.dart';
import 'log_message.dart';

enum PolarConnectionState {
  disconnected,
  connecting,
  connected,
}

class PolarRepository {
  final Polar _polar = Polar();

  // Streams ut mot ViewModel
  final _devicesController =
      StreamController<List<PolarDevice>>.broadcast();
  final _connectionStateController =
      StreamController<PolarConnectionState>.broadcast();
  final _logController =
      StreamController<LogMessage>.broadcast();

  Stream<List<PolarDevice>> get devicesStream =>
      _devicesController.stream;
  Stream<PolarConnectionState> get connectionStateStream =>
      _connectionStateController.stream;
  Stream<LogMessage> get logStream => _logController.stream;

  // Interna subscriptions
  StreamSubscription? _scanSub;
  StreamSubscription? _connectingSub;
  StreamSubscription? _connectedSub;
  StreamSubscription? _disconnectedSub;
  StreamSubscription? _featureReadySub;
  StreamSubscription? _accSub;
  // (gyroSub kommer senare)

  String? _currentDeviceId;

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
  /// Endast Polar-enheter returneras av `searchForDevice`, vilket
  /// uppfyller labbkravet att bara Polar ska visas.:contentReference[oaicite:13]{index=13}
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

      final already = devices.any(
          (d) => d.deviceId == device.deviceId);
      if (!already) {
        devices.add(device);
        _devicesController.add(List.unmodifiable(devices));
        _log('Found device: ${device.name} (${device.deviceId}), RSSI ${device.rssi}');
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
      // När anslutningen är klar och feature onlineStreaming är redo
      // triggas _featureReadySub och vi startar streaming där.
    } catch (e) {
      _log('Connection error: $e');
      // Här kommer ViewModel/Views visa en alert enligt labbkravet
    }
  }

  Future<void> disconnect() async {
    final id = _currentDeviceId;
    if (id == null) return;
    _log('Disconnecting from $id');
    await _polar.disconnectFromDevice(id);
    _currentDeviceId = null;
    await _accSub?.cancel();
    _accSub = null;
  }

  /// Startar ACC-stream (och senare gyro) så fort det är möjligt.
  Future<void> _startAccAndMaybeGyroStreaming(
      String identifier) async {
    try {
      final availableTypes =
          await _polar.getAvailableOnlineStreamDataTypes(identifier);
      _log('Available online stream types: $availableTypes');

      if (availableTypes.contains(PolarDataType.acc)) {
        _log('Starting ACC streaming...');
        _accSub = _polar.startAccStreaming(identifier).listen(
          (accData) {
            // JUST NU: bara logga att vi fått data.
            // Senare plockar vi ut x,y,z och räknar vinkel.
            _log(
                'ACC data received: ${accData.samples.length} samples');
          },
          onError: (error) {
            _log('ACC streaming error: $error');
          },
        );
      } else {
        _log('ACC streaming is NOT available on this device');
      }

      if (availableTypes.contains(PolarDataType.gyro)) {
        _log('Gyro streaming is available (we add it senare)');
        // TODO: startGyroStreaming på samma sätt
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

    await _devicesController.close();
    await _connectionStateController.close();
    await _logController.close();
  }
}
