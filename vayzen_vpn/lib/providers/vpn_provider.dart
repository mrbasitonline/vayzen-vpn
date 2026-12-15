import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:openvpn_flutter/openvpn_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/ip_info.dart';
import '../models/vpn_server.dart';
import '../services/ip_service.dart';
import '../services/ovpn_normalizer.dart';
import '../services/storage_service.dart';
import '../services/subscription_service.dart';
import '../services/vpngate_service.dart';

class VpnProvider extends ChangeNotifier {
  final VpnGateService _vpnGateService = VpnGateService();
  final IpService _ipService = IpService();
  final StorageService _storageService = StorageService();
  final SubscriptionService subscriptionService = SubscriptionService();

  late final OpenVPN _engine;
  StreamSubscription<VpnLog>? _logSubscription;
  Timer? _durationTimer;
  DateTime? _connectedAt;

  VPNStage _stage = VPNStage.disconnected;
  VpnStatus _vpnStatus = VpnStatus.empty();
  IpInfo _ipInfo = IpInfo.unknown();

  List<VpnServer> _publicServers = [];
  List<VpnServer> _customServers = [];
  Set<String> _favoriteIds = {};
  VpnServer? _selectedServer;

  bool _engineReady = false;
  bool _isLoadingServers = false;
  bool _isRefreshingIp = false;
  bool _autoFastest = true;
  bool _isBusy = false;
  String? _errorMessage;
  Duration _sessionDuration = Duration.zero;
  final List<String> _logs = [];

  VpnProvider() {
    _engine = OpenVPN(
      onVpnStatusChanged: _handleStatusChanged,
      onVpnStageChanged: _handleStageChanged,
    );
  }

  // Getters
  VPNStage get stage => _stage;
  VpnStatus get vpnStatus => _vpnStatus;
  IpInfo get ipInfo => _ipInfo;
  bool get isConnected => _stage == VPNStage.connected;
  bool get isConnecting =>
      _stage != VPNStage.disconnected &&
      _stage != VPNStage.connected &&
      _stage != VPNStage.error &&
      _stage != VPNStage.denied &&
      _stage != VPNStage.auth_failed;
  bool get isDisconnected =>
      _stage == VPNStage.disconnected ||
      _stage == VPNStage.error ||
      _stage == VPNStage.denied ||
      _stage == VPNStage.auth_failed;

  bool get isLoadingServers => _isLoadingServers;
  bool get isRefreshingIp => _isRefreshingIp;
  bool get autoFastest => _autoFastest;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  List<String> get logs => List.unmodifiable(_logs);
  Set<String> get favoriteIds => _favoriteIds;
  VpnServer? get selectedServer => _selectedServer;

  List<VpnServer> get allServers => [..._customServers, ..._publicServers];
  List<VpnServer> get customServers => List.unmodifiable(_customServers);

  int get countryCount =>
      allServers.map((s) => s.countryShort).where((c) => c.isNotEmpty).toSet().length;

  String get stageLabel {
    switch (_stage) {
      case VPNStage.connected:
        return 'PROTECTED';
      case VPNStage.connecting:
      case VPNStage.prepare:
      case VPNStage.vpn_generate_config:
      case VPNStage.get_config:
      case VPNStage.resolve:
      case VPNStage.tcp_connect:
      case VPNStage.udp_connect:
      case VPNStage.wait_connection:
        return 'CONNECTING...';
      case VPNStage.authenticating:
      case VPNStage.authentication:
      case VPNStage.auth_pending:
        return 'AUTHENTICATING...';
      case VPNStage.assign_ip:
      case VPNStage.add_routes:
        return 'ASSIGNING NEW IP...';
      case VPNStage.reconnect:
        return 'RECONNECTING...';
      case VPNStage.disconnecting:
      case VPNStage.exiting:
        return 'DISCONNECTING...';
      case VPNStage.denied:
        return 'PERMISSION DENIED';
      case VPNStage.auth_failed:
        return 'AUTH FAILED';
      case VPNStage.no_network:
        return 'NO INTERNET';
      case VPNStage.error:
        return 'CONNECTION ERROR';
      default:
        return 'NOT PROTECTED';
    }
  }

  String get formattedDuration {
    if (!isConnected) return '00:00:00';
    final raw = _vpnStatus.duration;
    if (raw != null && raw.isNotEmpty && raw != '00:00:00') {
      return raw;
    }
    final h = _sessionDuration.inHours.toString().padLeft(2, '0');
    final m = (_sessionDuration.inMinutes % 60).toString().padLeft(2, '0');
    final s = (_sessionDuration.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String get downloadSpeedLabel =>
      isConnected ? _formatSpeed(_vpnStatus.speedIn ?? 0) : '0 KB/s';

  String get uploadSpeedLabel =>
      isConnected ? _formatSpeed(_vpnStatus.speedOut ?? 0) : '0 KB/s';

  String get totalDownloadLabel =>
      _formatBytes(int.tryParse(_vpnStatus.byteIn ?? '0') ?? 0);

  String get totalUploadLabel =>
      _formatBytes(int.tryParse(_vpnStatus.byteOut ?? '0') ?? 0);

  Future<void> init() async {
    await subscriptionService.initialize();

    // Load cached data immediately for instant UI responsiveness.
    _customServers = await _storageService.loadCustomServers();
    _publicServers = await _storageService.loadCachedServers();
    _favoriteIds = await _storageService.loadFavoriteIds();
    _autoFastest = await _storageService.loadAutoFastest();
    final savedId = await _storageService.loadSelectedServerId();

    if (allServers.isNotEmpty) {
      _selectedServer = allServers.firstWhere(
        (s) => s.id == savedId,
        orElse: () => allServers.first,
      );
    }
    notifyListeners();

    await _initializeEngine();

    // Fetch live worldwide servers & current IP in parallel.
    unawaited(refreshIp());
    unawaited(refreshServers(silent: _publicServers.isNotEmpty));
  }

  Future<void> _initializeEngine() async {
    if (_engineReady) return;
    try {
      await _engine.initialize(
        groupIdentifier: 'group.com.vayzen.vpn',
        providerBundleIdentifier: 'com.vayzen.vpn.VPNExtension',
        localizedDescription: 'VAYZEN VPN',
      );
      _logSubscription?.cancel();
      _logSubscription = _engine.logStream.listen((log) {
        _appendLog(log.toString());
      });
      _engineReady = true;
      _appendLog('VAYZEN OpenVPN 2.7 engine initialized.');
    } catch (e) {
      _appendLog('Engine init error: $e');
    }
  }

  void _handleStatusChanged(VpnStatus? status) {
    if (status == null) return;
    _vpnStatus = status;
    notifyListeners();
  }

  void _handleStageChanged(VPNStage newStage, String rawStage) {
    final wasConnected = _stage == VPNStage.connected;
    _stage = newStage;
    _appendLog('Stage: ${newStage.name} ($rawStage)');

    if (newStage == VPNStage.connected) {
      _errorMessage = null;
      _startDurationTimer();
      // Delay briefly so tunnel routes settle before verifying new public IP.
      Future.delayed(const Duration(seconds: 2), () {
        if (_stage == VPNStage.connected) {
          refreshIp();
        }
      });
    } else if (newStage == VPNStage.disconnected) {
      _stopDurationTimer();
      _vpnStatus = VpnStatus.empty();
      if (wasConnected) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (_stage == VPNStage.disconnected) {
            refreshIp();
          }
        });
      }
    } else if (newStage == VPNStage.error || newStage == VPNStage.auth_failed) {
      _stopDurationTimer();
      _engine.lastError().then((err) {
        if (err != null && err.isNotEmpty) {
          _errorMessage = err;
          _appendLog('Error: $err');
          notifyListeners();
        }
      });
    } else if (newStage == VPNStage.denied) {
      _stopDurationTimer();
      _errorMessage = 'VPN permission was denied. Please allow VAYZEN to create a secure tunnel.';
    }

    notifyListeners();
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    _connectedAt = DateTime.now();
    _sessionDuration = Duration.zero;
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_connectedAt != null) {
        _sessionDuration = DateTime.now().difference(_connectedAt!);
        notifyListeners();
      }
    });
  }

  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = null;
    _connectedAt = null;
    _sessionDuration = Duration.zero;
  }

  Future<void> refreshServers({bool silent = false}) async {
    if (!silent) {
      _isLoadingServers = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final fetched = await _vpnGateService.fetchWorldwideServers();
      _publicServers = fetched;
      await _storageService.saveCachedServers(fetched);

      if (_selectedServer == null && allServers.isNotEmpty) {
        _selectedServer = allServers.first;
      } else if (_selectedServer != null && !_selectedServer!.isCustom) {
        final match = allServers.where((s) => s.id == _selectedServer!.id);
        if (match.isNotEmpty) {
          _selectedServer = match.first;
        }
      }
      _appendLog('Loaded ${fetched.length} worldwide nodes across $countryCount countries.');
    } catch (e) {
      if (_publicServers.isEmpty) {
        _errorMessage = 'Could not load worldwide servers. Pull to refresh.';
      }
      _appendLog('Server refresh failed: $e');
    } finally {
      _isLoadingServers = false;
      notifyListeners();
    }
  }

  Future<void> refreshIp() async {
    _isRefreshingIp = true;
    notifyListeners();
    try {
      _ipInfo = await _ipService.fetchCurrentIp();
    } finally {
      _isRefreshingIp = false;
      notifyListeners();
    }
  }

  Future<void> selectServer(VpnServer server, {bool connectNow = false}) async {
    if (server.isPro && !subscriptionService.hasProAccess) {
      _errorMessage = 'This VIP server requires VAYZEN Pro.';
      notifyListeners();
      return;
    }

    _selectedServer = server;
    _errorMessage = null;
    await _storageService.saveSelectedServerId(server.id);
    notifyListeners();

    if (connectNow) {
      if (isConnected || isConnecting) {
        await disconnect();
        await Future.delayed(const Duration(milliseconds: 500));
      }
      await connect(server: server);
    }
  }

  Future<void> toggleConnection() async {
    if (_isBusy) return;
    if (isConnected || isConnecting) {
      await disconnect();
    } else {
      await connect();
    }
  }

  Future<void> connect({VpnServer? server}) async {
    if (_isBusy) return;
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!_engineReady) {
        await _initializeEngine();
      }

      // Android 13+ requires notification permission for foreground VPN status.
      if (!kIsWeb && Platform.isAndroid) {
        final notifStatus = await Permission.notification.status;
        if (notifStatus.isDenied) {
          await Permission.notification.request();
        }
      }

      if (allServers.isEmpty) {
        await refreshServers();
      }

      VpnServer? target = server ?? _selectedServer;
      if (target == null && allServers.isNotEmpty) {
        target = allServers.first;
        _selectedServer = target;
      }

      if (target == null) {
        _errorMessage = 'No worldwide servers available yet. Tap Refresh Servers.';
        return;
      }

      final rawOvpn = target.decodedOvpnConfig;
      if (rawOvpn.trim().isEmpty) {
        _errorMessage = 'Invalid server configuration. Try another location.';
        return;
      }

      final normalizedOvpn = OvpnNormalizer.normalize(rawOvpn);
      _appendLog('Connecting to ${target.countryLong} (${target.ip})...');

      await _engine.connect(
        normalizedOvpn,
        'VAYZEN - ${target.countryLong}',
        username: target.username.isEmpty ? null : target.username,
        password: target.password.isEmpty ? null : target.password,
        bypassPackages: const [],
        certIsRequired: false,
      );
    } catch (e) {
      _errorMessage = 'Failed to start VPN: $e';
      _appendLog('Connect exception: $e');
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> connectToFastest() async {
    if (allServers.isEmpty) {
      await refreshServers();
    }
    if (allServers.isEmpty) return;

    final sorted = [...allServers]
      ..sort((a, b) => b.qualityScore.compareTo(a.qualityScore));
    await selectServer(sorted.first, connectNow: true);
  }

  Future<void> disconnect() async {
    _isBusy = true;
    notifyListeners();
    try {
      await _engine.disconnect();
      _appendLog('Disconnected from VAYZEN VPN.');
    } catch (e) {
      _appendLog('Disconnect error: $e');
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> toggleFavorite(String serverId) async {
    if (_favoriteIds.contains(serverId)) {
      _favoriteIds.remove(serverId);
    } else {
      _favoriteIds.add(serverId);
    }
    await _storageService.saveFavoriteIds(_favoriteIds);
    notifyListeners();
  }

  Future<void> setAutoFastest(bool value) async {
    _autoFastest = value;
    await _storageService.saveAutoFastest(value);
    notifyListeners();
  }

  Future<String?> addCustomServer({
    required String name,
    required String countryCode,
    required String ovpnConfig,
    String username = '',
    String password = '',
  }) async {
    final trimmedConfig = ovpnConfig.trim();
    if (!trimmedConfig.contains('remote ') && !trimmedConfig.contains('client')) {
      return 'Invalid .ovpn config. Must contain OpenVPN client/remote directives.';
    }

    final remoteMatch = RegExp(r'remote\s+([^\s]+)').firstMatch(trimmedConfig);
    final extractedIp = remoteMatch?.group(1) ?? 'Custom Host';

    final server = VpnServer(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      hostname: name.trim().isEmpty ? 'Custom VAYZEN Node' : name.trim(),
      ip: extractedIp,
      score: 9999999,
      ping: 0,
      speed: 0,
      countryLong: name.trim().isEmpty ? 'Custom Server' : name.trim(),
      countryShort: countryCode.trim().isEmpty ? 'XX' : countryCode.trim().toUpperCase(),
      numVpnSessions: 1,
      uptime: 0,
      openVpnConfigBase64: '',
      rawOvpnConfig: trimmedConfig,
      username: username.trim(),
      password: password.trim(),
      isPro: false,
      isCustom: true,
    );

    _customServers.insert(0, server);
    await _storageService.saveCustomServers(_customServers);
    _selectedServer = server;
    await _storageService.saveSelectedServerId(server.id);
    notifyListeners();
    return null;
  }

  Future<void> removeCustomServer(String id) async {
    _customServers.removeWhere((s) => s.id == id);
    await _storageService.saveCustomServers(_customServers);
    if (_selectedServer?.id == id) {
      _selectedServer = allServers.isNotEmpty ? allServers.first : null;
    }
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _appendLog(String line) {
    final now = DateTime.now();
    final ts =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    _logs.insert(0, '[$ts] $line');
    if (_logs.length > 100) {
      _logs.removeLast();
    }
  }

  static String _formatSpeed(int bytesPerSec) {
    if (bytesPerSec <= 0) return '0 KB/s';
    if (bytesPerSec >= 1024 * 1024) {
      return '${(bytesPerSec / (1024 * 1024)).toStringAsFixed(2)} MB/s';
    }
    return '${(bytesPerSec / 1024).toStringAsFixed(1)} KB/s';
  }

  static String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _logSubscription?.cancel();
    super.dispose();
  }
}
