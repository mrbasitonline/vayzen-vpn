import '../models/vpn_state.dart';

typedef StageCallback = void Function(VayzenStage stage, String rawMessage);
typedef StatusCallback = void Function(VayzenTrafficStatus status);
typedef LogCallback = void Function(String logLine);

abstract class VpnEngineAdapter {
  Future<void> initialize();

  Future<void> connect({
    required String config,
    required String name,
    String? username,
    String? password,
  });

  Future<void> disconnect();

  Future<String?> lastError();

  void dispose();
}
