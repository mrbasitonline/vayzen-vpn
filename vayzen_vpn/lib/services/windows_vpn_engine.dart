import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/vpn_state.dart';
import 'vpn_engine_adapter.dart';

/// Desktop Windows VPN engine powered by bundled OpenVPN + Wintun driver.
/// Spawns `openvpn\openvpn.exe` cleanly, streams real-time connection stages,
/// and reads OpenVPN's 1-second status file for live Download/Upload speed metrics.
class WindowsVpnEngine implements VpnEngineAdapter {
  final StageCallback onStageChanged;
  final StatusCallback onStatusChanged;
  final LogCallback onLog;

  Process? _process;
  Timer? _statusPollTimer;
  Directory? _sessionDir;
  File? _statusFile;
  DateTime? _connectedAt;
  String? _lastError;
  bool _manualDisconnect = false;
  int _prevByteIn = 0;
  int _prevByteOut = 0;

  WindowsVpnEngine({
    required this.onStageChanged,
    required this.onStatusChanged,
    required this.onLog,
  });

  String? _findOpenVpnExecutable() {
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = [
      '$exeDir${Platform.pathSeparator}openvpn${Platform.pathSeparator}openvpn.exe',
      '$exeDir${Platform.pathSeparator}bin${Platform.pathSeparator}openvpn.exe',
      r'C:\Program Files\OpenVPN\bin\openvpn.exe',
      r'C:\Program Files (x86)\OpenVPN\bin\openvpn.exe',
    ];

    for (final path in candidates) {
      if (File(path).existsSync()) {
        return path;
      }
    }
    return null;
  }

  @override
  Future<void> initialize() async {
    final exe = _findOpenVpnExecutable();
    if (exe != null) {
      onLog('VAYZEN Windows OpenVPN + Wintun engine ready ($exe).');
    } else {
      onLog(
        'Warning: openvpn.exe not found next to app or in Program Files\\OpenVPN\\bin.',
      );
    }
  }

  @override
  Future<void> connect({
    required String config,
    required String name,
    String? username,
    String? password,
  }) async {
    await disconnect();
    _manualDisconnect = false;
    _lastError = null;
    _prevByteIn = 0;
    _prevByteOut = 0;

    final openVpnPath = _findOpenVpnExecutable();
    if (openVpnPath == null) {
      _lastError =
          'OpenVPN engine binary (openvpn.exe) is missing. Please reinstall VAYZEN VPN.';
      onStageChanged(VayzenStage.error, _lastError!);
      return;
    }

    final openVpnDir = File(openVpnPath).parent.path;
    final hasWintun =
        File('$openVpnDir${Platform.pathSeparator}wintun.dll').existsSync();

    // Prepare isolated session temp files
    final tempBase = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}vayzen_vpn',
    );
    if (!tempBase.existsSync()) {
      tempBase.createSync(recursive: true);
    }
    _sessionDir = tempBase;

    final ovpnFile =
        File('${tempBase.path}${Platform.pathSeparator}active.ovpn');
    final authFile =
        File('${tempBase.path}${Platform.pathSeparator}auth.txt');
    _statusFile =
        File('${tempBase.path}${Platform.pathSeparator}status.log');

    if (_statusFile!.existsSync()) {
      try {
        _statusFile!.deleteSync();
      } catch (_) {}
    }

    // Only supply --auth-user-pass if the .ovpn config asks for it OR custom
    // credentials were explicitly provided. VPNGate /api/iphone/ profiles use
    // embedded client certificates (<cert>/<key>) and can reject unexpected user/pass.
    final configAsksForAuth = config
        .replaceAll('\r\n', '\n')
        .split('\n')
        .any((line) => line.trim().toLowerCase().startsWith('auth-user-pass'));

    final cleanedLines = config
        .replaceAll('\r\n', '\n')
        .split('\n')
        .where((line) => !line.trim().toLowerCase().startsWith('auth-user-pass'))
        .toList();

    final hasExplicitUserPass = (username != null && username.isNotEmpty) ||
        (password != null && password.isNotEmpty);

    await ovpnFile.writeAsString('${cleanedLines.join('\n')}\n');

    final args = <String>[
      '--config',
      ovpnFile.path,
      '--status',
      _statusFile!.path,
      '1',
      '--status-version',
      '2',
      '--verb',
      '3',
      '--auth-nocache',
      '--connect-retry',
      '2',
      '--connect-retry-max',
      '2',
    ];

    if (hasWintun) {
      args.addAll(['--windows-driver', 'wintun']);
    }

    if (configAsksForAuth || hasExplicitUserPass) {
      final user = (username != null && username.isNotEmpty) ? username : 'vpn';
      final pass = (password != null && password.isNotEmpty) ? password : 'vpn';
      await authFile.writeAsString('$user\n$pass\n');
      args.addAll(['--auth-user-pass', authFile.path]);
    }

    onStageChanged(VayzenStage.connecting, 'Starting OpenVPN tunnel...');
    onLog('Launching OpenVPN (${hasWintun ? "Wintun" : "TAP"} driver) for $name...');

    try {
      final proc = await Process.start(
        openVpnPath,
        args,
        workingDirectory: openVpnDir,
        runInShell: false,
      );
      _process = proc;

      proc.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(_handleLogLine);

      proc.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) => _handleLogLine('[ERR] $line'));

      unawaited(
        proc.exitCode.then((code) {
          _stopStatusPolling();
          _process = null;
          if (_manualDisconnect) {
            onStageChanged(VayzenStage.disconnected, 'Disconnected');
            return;
          }
          if (code != 0) {
            _lastError ??=
                'OpenVPN stopped unexpectedly (code $code). Run VAYZEN as Administrator or try another server.';
            onLog('OpenVPN exited with code $code.');
            onStageChanged(VayzenStage.error, _lastError!);
          } else {
            onStageChanged(VayzenStage.disconnected, 'Tunnel closed');
          }
        }),
      );
    } catch (e) {
      _lastError = 'Failed to launch Windows VPN engine: $e';
      onStageChanged(VayzenStage.error, _lastError!);
    }
  }

  void _handleLogLine(String rawLine) {
    final line = rawLine.trim();
    if (line.isEmpty) return;
    onLog(line);

    final lower = line.toLowerCase();

    if (lower.contains('initialization sequence completed')) {
      _connectedAt = DateTime.now();
      _startStatusPolling();
      onStageChanged(VayzenStage.connected, 'Connected');
    } else if (lower.contains('auth_failed') ||
        lower.contains('authentication failed')) {
      _lastError = 'Server rejected authentication. Try another location.';
      onStageChanged(VayzenStage.authFailed, _lastError!);
    } else if (lower.contains('access is denied') ||
        lower.contains('elevation') ||
        lower.contains('creating wintun adapter failed')) {
      _lastError =
          'Administrator rights required to create VPN tunnel. Right-click VAYZEN → Run as Administrator.';
      onStageChanged(VayzenStage.denied, _lastError!);
    } else if (lower.contains('tls: initial packet') ||
        lower.contains('peer connection initiated') ||
        lower.contains('verify ok')) {
      onStageChanged(VayzenStage.authenticating, 'Authenticating...');
    } else if (lower.contains('wintun') ||
        lower.contains('opened utun') ||
        lower.contains('route addition') ||
        lower.contains('netsh') ||
        lower.contains('ifconfig')) {
      onStageChanged(VayzenStage.assigningIp, 'Assigning virtual IP...');
    } else if (lower.contains('restart pause') ||
        lower.contains('sigusr1')) {
      onStageChanged(VayzenStage.reconnecting, 'Reconnecting...');
    }
  }

  void _startStatusPolling() {
    _stopStatusPolling();
    _statusPollTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final file = _statusFile;
      if (file == null || !file.existsSync()) return;

      try {
        final content = await file.readAsString();
        int readBytes = _prevByteIn;
        int writeBytes = _prevByteOut;

        for (final line in content.split('\n')) {
          final trimmed = line.trim();
          if (trimmed.startsWith('TUN/TAP read bytes,')) {
            writeBytes = int.tryParse(trimmed.split(',')[1].trim()) ?? writeBytes;
          } else if (trimmed.startsWith('TUN/TAP write bytes,')) {
            readBytes = int.tryParse(trimmed.split(',')[1].trim()) ?? readBytes;
          }
        }

        final deltaIn = (readBytes - _prevByteIn).clamp(0, 1 << 30);
        final deltaOut = (writeBytes - _prevByteOut).clamp(0, 1 << 30);
        _prevByteIn = readBytes;
        _prevByteOut = writeBytes;

        final elapsed = _connectedAt != null
            ? DateTime.now().difference(_connectedAt!)
            : Duration.zero;
        final h = elapsed.inHours.toString().padLeft(2, '0');
        final m = (elapsed.inMinutes % 60).toString().padLeft(2, '0');
        final s = (elapsed.inSeconds % 60).toString().padLeft(2, '0');

        onStatusChanged(
          VayzenTrafficStatus(
            duration: '$h:$m:$s',
            byteIn: readBytes,
            byteOut: writeBytes,
            speedIn: deltaIn,
            speedOut: deltaOut,
          ),
        );
      } catch (_) {
        // File might be mid-write by openvpn.exe; skip tick cleanly.
      }
    });
  }

  void _stopStatusPolling() {
    _statusPollTimer?.cancel();
    _statusPollTimer = null;
    _connectedAt = null;
  }

  @override
  Future<void> disconnect() async {
    _manualDisconnect = true;
    _stopStatusPolling();

    final proc = _process;
    if (proc != null) {
      onStageChanged(VayzenStage.disconnecting, 'Disconnecting...');
      try {
        proc.kill(ProcessSignal.sigterm);
        // Ensure child process terminates cleanly on Windows
        await Process.run(
          'taskkill',
          ['/F', '/T', '/PID', '${proc.pid}'],
          runInShell: false,
        );
      } catch (_) {}
      _process = null;
    }

    // Clean up temporary auth file
    try {
      final auth =
          File('${_sessionDir?.path ?? ''}${Platform.pathSeparator}auth.txt');
      if (auth.existsSync()) auth.deleteSync();
    } catch (_) {}

    onStatusChanged(VayzenTrafficStatus.empty);
    onStageChanged(VayzenStage.disconnected, 'Disconnected');
  }

  @override
  Future<String?> lastError() async => _lastError;

  @override
  void dispose() {
    unawaited(disconnect());
  }
}
