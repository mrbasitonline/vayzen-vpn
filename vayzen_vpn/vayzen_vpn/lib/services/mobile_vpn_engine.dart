import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:openvpn_flutter/openvpn_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/vpn_state.dart';
import 'vpn_engine_adapter.dart';

/// Native OpenVPN 2.7 engine adapter for Android, iOS, and macOS.
class MobileVpnEngine implements VpnEngineAdapter {
  final StageCallback onStageChanged;
  final StatusCallback onStatusChanged;
  final LogCallback onLog;

  late final OpenVPN _engine;
  StreamSubscription<VpnLog>? _logSubscription;
  bool _initialized = false;

  MobileVpnEngine({
    required this.onStageChanged,
    required this.onStatusChanged,
    required this.onLog,
  }) {
    _engine = OpenVPN(
      onVpnStatusChanged: (status) {
        if (status == null) return;
        onStatusChanged(
          VayzenTrafficStatus(
            duration: status.duration ?? '00:00:00',
            byteIn: int.tryParse(status.byteIn ?? '0') ?? 0,
            byteOut: int.tryParse(status.byteOut ?? '0') ?? 0,
            speedIn: status.speedIn ?? 0,
            speedOut: status.speedOut ?? 0,
          ),
        );
      },
      onVpnStageChanged: (stage, raw) {
        onStageChanged(_mapStage(stage), raw);
      },
    );
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    await _engine.initialize(
      groupIdentifier: 'group.com.vayzen.vpn',
      providerBundleIdentifier: 'com.vayzen.vpn.VPNExtension',
      localizedDescription: 'VAYZEN VPN',
    );
    _logSubscription?.cancel();
    _logSubscription = _engine.logStream.listen((log) {
      onLog(log.toString());
    });
    _initialized = true;
    onLog('VAYZEN Mobile OpenVPN 2.7 engine initialized.');
  }

  @override
  Future<void> connect({
    required String config,
    required String name,
    String? username,
    String? password,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    // Android 13+ requires notification permission for foreground VPN status.
    if (!kIsWeb && Platform.isAndroid) {
      final notifStatus = await Permission.notification.status;
      if (notifStatus.isDenied) {
        await Permission.notification.request();
      }
    }

    final configAsksForAuth = config
        .replaceAll('\r\n', '\n')
        .split('\n')
        .any((line) => line.trim().toLowerCase().startsWith('auth-user-pass'));
    final hasExplicitUserPass = (username != null && username.isNotEmpty) ||
        (password != null && password.isNotEmpty);

    await _engine.connect(
      config,
      name,
      username: (configAsksForAuth || hasExplicitUserPass)
          ? ((username != null && username.isNotEmpty) ? username : 'vpn')
          : null,
      password: (configAsksForAuth || hasExplicitUserPass)
          ? ((password != null && password.isNotEmpty) ? password : 'vpn')
          : null,
      bypassPackages: const [],
      certIsRequired: false,
    );
  }

  @override
  Future<void> disconnect() async {
    await _engine.disconnect();
  }

  @override
  Future<String?> lastError() => _engine.lastError();

  @override
  void dispose() {
    _logSubscription?.cancel();
  }

  static VayzenStage _mapStage(VPNStage stage) {
    switch (stage) {
      case VPNStage.connected:
        return VayzenStage.connected;
      case VPNStage.connecting:
      case VPNStage.prepare:
      case VPNStage.vpn_generate_config:
      case VPNStage.get_config:
      case VPNStage.resolve:
      case VPNStage.tcp_connect:
      case VPNStage.udp_connect:
      case VPNStage.wait_connection:
        return VayzenStage.connecting;
      case VPNStage.authenticating:
      case VPNStage.authentication:
      case VPNStage.auth_pending:
        return VayzenStage.authenticating;
      case VPNStage.assign_ip:
      case VPNStage.add_routes:
        return VayzenStage.assigningIp;
      case VPNStage.reconnect:
        return VayzenStage.reconnecting;
      case VPNStage.disconnecting:
      case VPNStage.exiting:
        return VayzenStage.disconnecting;
      case VPNStage.denied:
        return VayzenStage.denied;
      case VPNStage.auth_failed:
        return VayzenStage.authFailed;
      case VPNStage.no_network:
        return VayzenStage.noNetwork;
      case VPNStage.error:
        return VayzenStage.error;
      default:
        return VayzenStage.disconnected;
    }
  }
}
