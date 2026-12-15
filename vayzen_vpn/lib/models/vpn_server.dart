import 'dart:convert';

class VpnServer {
  final String id;
  final String hostname;
  final String ip;
  final int score;
  final int ping;
  final int speed; // bits per second
  final String countryLong;
  final String countryShort;
  final int numVpnSessions;
  final int uptime;
  final String openVpnConfigBase64;
  final String? rawOvpnConfig;
  final String username;
  final String password;
  final bool isPro;
  final bool isCustom;

  const VpnServer({
    required this.id,
    required this.hostname,
    required this.ip,
    required this.score,
    required this.ping,
    required this.speed,
    required this.countryLong,
    required this.countryShort,
    required this.numVpnSessions,
    required this.uptime,
    required this.openVpnConfigBase64,
    this.rawOvpnConfig,
    this.username = 'vpn',
    this.password = 'vpn',
    this.isPro = false,
    this.isCustom = false,
  });

  double get speedMbps => speed / 1000000.0;

  String get formattedSpeed {
    if (isCustom && speed == 0) return 'Custom';
    if (speedMbps >= 100) return '${speedMbps.toStringAsFixed(0)} Mbps';
    if (speedMbps >= 1) return '${speedMbps.toStringAsFixed(1)} Mbps';
    return '${(speed / 1000).toStringAsFixed(0)} Kbps';
  }

  String get formattedPing {
    if (ping <= 0) return 'Auto';
    return '$ping ms';
  }

  /// Signal quality from 1 (weak) to 4 (excellent).
  int get signalBars {
    if (isCustom) return 4;
    if (ping > 0 && ping <= 60 && speedMbps >= 20) return 4;
    if (ping > 0 && ping <= 120 && speedMbps >= 8) return 3;
    if (ping > 0 && ping <= 220 && speedMbps >= 2) return 2;
    return 1;
  }

  /// Higher is better for smart auto-selection.
  double get qualityScore {
    if (isCustom) return 1000000;
    final pingPenalty = ping <= 0 ? 150.0 : ping.toDouble();
    final speedBonus = speedMbps.clamp(0.0, 500.0) * 15.0;
    final scoreBonus = (score / 100000.0).clamp(0.0, 200.0);
    return speedBonus + scoreBonus - (pingPenalty * 1.4);
  }

  /// Converts ISO 3166-1 alpha-2 country code (e.g. "US") to flag emoji.
  String get flagEmoji {
    final code = countryShort.trim().toUpperCase();
    if (code.length != 2) return '🌐';
    final first = code.codeUnitAt(0);
    final second = code.codeUnitAt(1);
    if (first < 65 || first > 90 || second < 65 || second > 90) {
      return '🌐';
    }
    return String.fromCharCodes([
      0x1F1E6 + (first - 65),
      0x1F1E6 + (second - 65),
    ]);
  }

  String get decodedOvpnConfig {
    if (rawOvpnConfig != null && rawOvpnConfig!.trim().isNotEmpty) {
      return rawOvpnConfig!;
    }
    try {
      final normalized = base64.normalize(openVpnConfigBase64.trim());
      return utf8.decode(base64.decode(normalized), allowMalformed: true);
    } catch (_) {
      return '';
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'hostname': hostname,
        'ip': ip,
        'score': score,
        'ping': ping,
        'speed': speed,
        'countryLong': countryLong,
        'countryShort': countryShort,
        'numVpnSessions': numVpnSessions,
        'uptime': uptime,
        'openVpnConfigBase64': openVpnConfigBase64,
        'rawOvpnConfig': rawOvpnConfig,
        'username': username,
        'password': password,
        'isPro': isPro,
        'isCustom': isCustom,
      };

  factory VpnServer.fromJson(Map<String, dynamic> json) {
    return VpnServer(
      id: (json['id'] ?? '').toString(),
      hostname: (json['hostname'] ?? 'VAYZEN Node').toString(),
      ip: (json['ip'] ?? '').toString(),
      score: (json['score'] as num?)?.toInt() ?? 0,
      ping: (json['ping'] as num?)?.toInt() ?? 0,
      speed: (json['speed'] as num?)?.toInt() ?? 0,
      countryLong: (json['countryLong'] ?? 'Unknown').toString(),
      countryShort: (json['countryShort'] ?? '').toString(),
      numVpnSessions: (json['numVpnSessions'] as num?)?.toInt() ?? 0,
      uptime: (json['uptime'] as num?)?.toInt() ?? 0,
      openVpnConfigBase64: (json['openVpnConfigBase64'] ?? '').toString(),
      rawOvpnConfig: json['rawOvpnConfig'] as String?,
      username: (json['username'] ?? 'vpn').toString(),
      password: (json['password'] ?? 'vpn').toString(),
      isPro: json['isPro'] == true,
      isCustom: json['isCustom'] == true,
    );
  }
}
