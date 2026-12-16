/// Platform-independent VPN lifecycle states used across Android, iOS, and Windows.
enum VayzenStage {
  disconnected,
  connecting,
  authenticating,
  assigningIp,
  connected,
  reconnecting,
  disconnecting,
  denied,
  authFailed,
  noNetwork,
  error,
}

class VayzenTrafficStatus {
  final String duration;
  final int byteIn;
  final int byteOut;
  final int speedIn; // bytes per second
  final int speedOut; // bytes per second

  const VayzenTrafficStatus({
    this.duration = '00:00:00',
    this.byteIn = 0,
    this.byteOut = 0,
    this.speedIn = 0,
    this.speedOut = 0,
  });

  static const VayzenTrafficStatus empty = VayzenTrafficStatus();
}
