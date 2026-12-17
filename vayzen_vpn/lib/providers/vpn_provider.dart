import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/ip_info.dart';
import '../models/vpn_server.dart';
import '../models/vpn_state.dart';
import '../services/ip_service.dart';
import '../services/ovpn_normalizer.dart';
import '../services/storage_service.dart';
import '../services/subscription_service.dart';
import '../services/vpn_engine_adapter.dart';
import '../services/vpn_engine_factory.dart';
import '../services/vpngate_service.dart';

class VpnProvider extends ChangeNotifier {
  static const int _maxAutoFailoverAttempts = 5;
  static const Duration _connectAttemptTimeout = Duration(seconds: 14);

  final VpnGateService _vpnGateService = VpnGateService();
  final IpService _ipService = IpService();
  final StorageService _storageService = StorageService();
  final SubscriptionService subscriptionService = SubscriptionService();

  late final VpnEngineAdapter _engine;
  Timer? _durationTimer;
  Timer? _attemptTimeoutTimer;
  DateTime? _connectedAt;

  VayzenStage _stage = VayzenStage.disconnected;
  VayzenTrafficStatus _vpnStatus = VayzenTrafficStatus.empty;
  IpInfo _ipInfo = IpInfo.unknown();

  List<VpnServer> _publicServers = [];
  List<VpnServer> _customServers = [];
  Set<String> _favoriteIds = {};
  final Set<String> _failedServerIds = {};
  VpnServer? _selectedServer;

  bool _engineReady = false;
  bool _isLoadingServers = false;
  bool _isRefreshingIp = false;
  bool _autoFastest = true;
  bool _isBusy = false;
  bool _allowFailover = false;
  bool _userCancelled = false;
  int _failoverAttempt = 0;
  String? _preferredCountryCode;
  String? _errorMessage;
  Duration _sessionDuration = Duration.zero;
  final List<String> _logs = [];

  VpnProvider() {
    _engine = createPlatformVpnEngine(
      onStatusChanged: _handleStatusChanged,
      onStageChanged: _handleStageChanged,
      onLog: _appendLog,
    );
  }

  // Getters
  VayzenStage get stage => _stage;
  VayzenTrafficStatus get vpnStatus => _vpnStatus;
  IpInfo get ipInfo => _ipInfo;
  bool get isConnected => _stage == VayzenStage.connected;
  bool get isConnecting =>
      _stage == VayzenStage.connecting ||
      _stage == VayzenStage.authenticating ||
      _stage == VayzenStage.assigningIp ||
      _stage == VayzenStage.reconnecting ||
      _stage == VayzenStage.disconnecting;
  bool get isDisconnected => !isConnected && !isConnecting;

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

  int get countryCount => allServers
      .map((s) => s.countryShort)
      .where((c) => c.isNotEmpty)
      .toSet()
      .length;

  String get stageLabel {
    if (isConnecting && _failoverAttempt > 1) {
      return 'TRYING NODE $_failoverAttempt/$_maxAutoFailoverAttempts...';
    }
    switch (_stage) {
      case VayzenStage.connected:
        return 'PROTECTED';
      case VayzenStage.connecting:
        return 'CONNECTING...';
      case VayzenStage.authenticating:
        return 'AUTHENTICATING...';
      case VayzenStage.assigningIp:
        return 'ASSIGNING NEW IP...';
      case VayzenStage.reconnecting:
        return 'RECONNECTING...';
      case VayzenStage.disconnecting:
        return 'DISCONNECTING...';
      case VayzenStage.denied:
        return 'PERMISSION DENIED';
      case VayzenStage.authFailed:
        return 'AUTH FAILED';
      case VayzenStage.noNetwork:
        return 'NO INTERNET';
      case VayzenStage.error:
        return 'CONNECTION ERROR';
      case VayzenStage.disconnected:
        return 'NOT PROTECTED';
    }
  }

  String get formattedDuration {
    if (!isConnected) return '00:00:00';
    final raw = _vpnStatus.duration;
    if (raw.isNotEmpty && raw != '00:00:00') {
      return raw;
    }
    final h = _sessionDuration.inHours.toString().padLeft(2, '0');
    final m = (_sessionDuration.inMinutes % 60).toString().padLeft(2, '0');
    final s = (_sessionDuration.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String get downloadSpeedLabel =>
      isConnected ? _formatSpeed(_vpnStatus.speedIn) : '0 KB/s';

  String get uploadSpeedLabel =>
      isConnected ? _formatSpeed(_vpnStatus.speedOut) : '0 KB/s';

  String get totalDownloadLabel => _formatBytes(_vpnStatus.byteIn);

  String get totalUploadLabel => _formatBytes(_vpnStatus.byteOut);

  Future<void> init() async {
    await subscriptionService.initialize();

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

    unawaited(refreshIp());
    unawaited(refreshServers(silent: _publicServers.isNotEmpty));
  }

  Future<void> _initializeEngine() async {
    if (_engineReady) return;
    try {
      await _engine.initialize();
      _engineReady = true;
    } catch (e) {
      _appendLog('Engine init error: $e');
    }
  }

  void _handleStatusChanged(VayzenTrafficStatus status) {
    _vpnStatus = status;
    notifyListeners();
  }

  void _handleStageChanged(VayzenStage newStage, String rawStage) {
    final wasConnected = _stage == VayzenStage.connected;
    _stage = newStage;
    _appendLog('Stage: ${newStage.name} ($rawStage)');

    if (newStage == VayzenStage.connected) {
      _cancelAttemptTimeout();
      _allowFailover = false;
      _failoverAttempt = 0;
      _errorMessage = null;
      _startDurationTimer();
      Future.delayed(const Duration(seconds: 2), () {
        if (_stage == VayzenStage.connected) {
          refreshIp();
        }
      });
    } else if (newStage == VayzenStage.disconnected) {
      _stopDurationTimer();
      _vpnStatus = VayzenTrafficStatus.empty;
      if (wasConnected) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (_stage == VayzenStage.disconnected) {
            refreshIp();
          }
        });
      }
    } else if (newStage == VayzenStage.error ||
        newStage == VayzenStage.authFailed) {
      _cancelAttemptTimeout();
      _stopDurationTimer();
      if (_canAutoFailover()) {
        unawaited(_tryNextFailoverNode('Node rejected connection'));
        return;
      }
      _engine.lastError().then((err) {
        if (err != null && err.isNotEmpty) {
          _errorMessage = err;
          _appendLog('Error: $err');
          notifyListeners();
        }
      });
    } else if (newStage == VayzenStage.denied) {
      _cancelAttemptTimeout();
      _allowFailover = false;
      _stopDurationTimer();
      _engine.lastError().then((err) {
        _errorMessage = (err != null && err.isNotEmpty)
            ? err
            : 'VPN permission was denied. Please allow VAYZEN to create a secure tunnel.';
        notifyListeners();
      });
    }

    notifyListeners();
  }

  bool _canAutoFailover() {
    return _allowFailover &&
        !_userCancelled &&
        _selectedServer != null &&
        !_selectedServer!.isCustom &&
        _failoverAttempt < _maxAutoFailoverAttempts;
  }

  Future<void> _tryNextFailoverNode(String reason) async {
    final failed = _selectedServer;
    if (failed != null) {
      _failedServerIds.add(failed.id);
    }

    final next = _pickNextCandidate();
    if (next == null) {
      _allowFailover = false;
      _failoverAttempt = 0;
      _errorMessage =
          '$reason. Refresh worldwide servers or try another country.';
      notifyListeners();
      return;
    }

    _failoverAttempt += 1;
    _selectedServer = next;
    _errorMessage = null;
    _appendLog(
      'Auto-failover ($_failoverAttempt/$_maxAutoFailoverAttempts): switching to ${next.countryLong} (${next.ip}) after $reason.',
    );
    notifyListeners();

    await _engine.disconnect();
    if (_userCancelled) return;
    await Future.delayed(const Duration(milliseconds: 350));
    if (_userCancelled) return;
    await _startSingleAttempt(next);
  }

  VpnServer? _pickNextCandidate() {
    final candidates = _publicServers
        .where((s) => !_failedServerIds.contains(s.id))
        .toList();
    if (candidates.isEmpty) return null;

    // First prefer another node in the same country the user chose.
    if (_preferredCountryCode != null && _preferredCountryCode!.isNotEmpty) {
      final sameCountry = candidates
          .where((s) => s.countryShort == _preferredCountryCode)
          .toList();
      if (sameCountry.isNotEmpty) {
        return sameCountry.first;
      }
    }
    return candidates.first;
  }

  void _startAttemptTimeout(VpnServer target) {
    _cancelAttemptTimeout();
    _attemptTimeoutTimer = Timer(_connectAttemptTimeout, () {
      if (_stage != VayzenStage.connected && !_userCancelled) {
        _appendLog('Connection to ${target.ip} timed out after 14s.');
        if (_canAutoFailover()) {
          unawaited(_tryNextFailoverNode('Server timeout'));
        } else {
          unawaited(disconnect());
          _errorMessage = 'Connection timed out. Tap Smart Connect to try another server.';
          notifyListeners();
        }
      }
    });
  }

  void _cancelAttemptTimeout() {
    _attemptTimeoutTimer?.cancel();
    _attemptTimeoutTimer = null;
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
      _failedServerIds.clear();
      await _storageService.saveCachedServers(fetched);

      if (_selectedServer == null && allServers.isNotEmpty) {
        _selectedServer = allServers.first;
      } else if (_selectedServer != null && !_selectedServer!.isCustom) {
        final match = allServers.where((s) => s.id == _selectedServer!.id);
        if (match.isNotEmpty) {
          _selectedServer = match.first;
        }
      }
      _appendLog(
        'Loaded ${fetched.length} worldwide nodes across $countryCount countries.',
      );
    } catch (e) {
      if (_publicServers.isEmpty) {
        _errorMessage = 'Could not load worldwide servers. Click Refresh.';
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
    _preferredCountryCode = server.countryShort;
    _errorMessage = null;
    await _storageService.saveSelectedServerId(server.id);
    notifyListeners();

    if (connectNow) {
      if (isConnected || isConnecting) {
        await disconnect();
        await Future.delayed(const Duration(milliseconds: 400));
      }
      await connect(server: server, allowFailover: !server.isCustom);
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

  Future<void> connect({VpnServer? server, bool allowFailover = true}) async {
    if (_isBusy) return;
    _isBusy = true;
    _userCancelled = false;
    _errorMessage = null;
    _failoverAttempt = 1;
    notifyListeners();

    try {
      if (!_engineReady) {
        await _initializeEngine();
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
        _errorMessage =
            'No worldwide servers available yet. Tap Refresh Servers.';
        return;
      }

      _allowFailover = allowFailover && !target.isCustom;
      _preferredCountryCode = server?.countryShort;

      await _startSingleAttempt(target);
    } catch (e) {
      _errorMessage = 'Failed to start VPN: $e';
      _appendLog('Connect exception: $e');
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _startSingleAttempt(VpnServer target) async {
    final rawOvpn = target.decodedOvpnConfig;
    if (rawOvpn.trim().isEmpty) {
      if (_canAutoFailover()) {
        await _tryNextFailoverNode('Empty profile');
        return;
      }
      _errorMessage = 'Invalid server configuration. Try another location.';
      return;
    }

    final normalizedOvpn = OvpnNormalizer.normalize(rawOvpn);
    _appendLog('Connecting to ${target.countryLong} (${target.ip})...');
    _startAttemptTimeout(target);

    await _engine.connect(
      config: normalizedOvpn,
      name: 'VAYZEN - ${target.countryLong}',
      username: target.username,
      password: target.password,
    );
  }

  Future<void> connectToFastest() async {
    if (allServers.isEmpty) {
      await refreshServers();
    }
    if (allServers.isEmpty) return;

    final available = allServers
        .where((s) => !_failedServerIds.contains(s.id))
        .toList();
    final pool = available.isNotEmpty ? available : allServers;
    final sorted = [...pool]
      ..sort((a, b) => b.qualityScore.compareTo(a.qualityScore));

    _preferredCountryCode = null;
    if (isConnected || isConnecting) {
      await disconnect();
      await Future.delayed(const Duration(milliseconds: 350));
    }
    _selectedServer = sorted.first;
    await _storageService.saveSelectedServerId(sorted.first.id);
    await connect(server: sorted.first, allowFailover: true);
  }

  Future<void> disconnect() async {
    _userCancelled = true;
    _allowFailover = false;
    _failoverAttempt = 0;
    _cancelAttemptTimeout();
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
    if (!trimmedConfig.contains('remote ') &&
        !trimmedConfig.contains('client')) {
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
      countryShort: countryCode.trim().isEmpty
          ? 'XX'
          : countryCode.trim().toUpperCase(),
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
    _cancelAttemptTimeout();
    _durationTimer?.cancel();
    _engine.dispose();
    super.dispose();
  }
}
