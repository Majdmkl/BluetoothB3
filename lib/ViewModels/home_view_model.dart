import 'dart:async';

import 'package:flutter/foundation.dart';

import '../Model/polar_device.dart';
import '../Model/polar_repository.dart';
import '../Model/log_message.dart';

class HomeViewModel extends ChangeNotifier {
  final PolarRepository _repository;

  List<PolarDevice> _devices = [];
  List<LogMessage> _logs = [];
  PolarConnectionState _connectionState = PolarConnectionState.disconnected;
  StreamSubscription? _devicesSub;
  StreamSubscription? _stateSub;
  StreamSubscription? _logSub;

  // 🔹 Ny flagga
  bool _isScanning = false;

  List<PolarDevice> get devices => _devices;
  List<LogMessage> get logs => _logs;
  PolarConnectionState get connectionState => _connectionState;

  bool get isScanning => _isScanning;

  HomeViewModel(this._repository) {
    _devicesSub = _repository.devicesStream.listen((devices) {
      _devices = devices;
      notifyListeners();
    });

    _stateSub =
        _repository.connectionStateStream.listen((state) {
      _connectionState = state;
      notifyListeners();
    });

    _logSub = _repository.logStream.listen((log) {
      _logs = [..._logs, log];
      notifyListeners();
    });
  }

  void startScan() {
    _isScanning = true;          // 🔹 sätt true
    notifyListeners();
    _repository.startScan();
  }

  void stopScan() {
    _isScanning = false;         // 🔹 sätt false
    notifyListeners();
    _repository.stopScan();
  }

  Future<void> connect(PolarDevice device) async {
    await _repository.connectToDevice(device.deviceId);
  }

  Future<void> disconnect() async {
    await _repository.disconnect();
  }

  /// Anropas när användaren trycker på "clear logs"
  void clearLogs() {
    _logs = [];
    notifyListeners();
  }

  @override
  void dispose() {
    _devicesSub?.cancel();
    _stateSub?.cancel();
    _logSub?.cancel();
    _repository.dispose();
    super.dispose();
  }
}
