class PolarDevice {
  final String deviceId;  // t.ex. "AE0F8E27"
  final String name;      // t.ex. "Polar Verity Sense"
  final int rssi;         // signalstyrka, kan visas i UI

  PolarDevice({
    required this.deviceId,
    required this.name,
    required this.rssi,
  });
}