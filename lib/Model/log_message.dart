class LogMessage {
  final DateTime timestamp;
  final String text;

  LogMessage(this.text) : timestamp = DateTime.now();
}