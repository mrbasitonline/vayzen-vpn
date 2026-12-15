import 'dart:async';
import 'package:http/http.dart' as http;
import '../models/vpn_server.dart';

class VpnGateService {
  static const List<String> _endpoints = [
    'https://www.vpngate.net/api/iphone/',
    'http://www.vpngate.net/api/iphone/',
  ];

  Future<List<VpnServer>> fetchWorldwideServers() async {
    Object? lastError;

    for (final endpoint in _endpoints) {
      try {
        final response = await http
            .get(
              Uri.parse(endpoint),
              headers: const {
                'User-Agent': 'VAYZEN-VPN/1.0',
                'Accept': 'text/plain,text/csv,*/*',
              },
            )
            .timeout(const Duration(seconds: 18));

        if (response.statusCode == 200 && response.body.isNotEmpty) {
          final parsed = _parseCsv(response.body);
          if (parsed.isNotEmpty) {
            return parsed;
          }
        }
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception(
      'Unable to reach worldwide server directory. Check your internet connection. ($lastError)',
    );
  }

  List<VpnServer> _parseCsv(String csvBody) {
    final lines = csvBody.replaceAll('\r\n', '\n').split('\n');
    final serversByIp = <String, VpnServer>{};

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty ||
          line.startsWith('*') ||
          line.startsWith('#') ||
          line.startsWith('HostName,')) {
        continue;
      }

      // VPNGate CSV has 15 columns; column 14 is base64 OpenVPN config.
      final cols = line.split(',');
      if (cols.length < 15) continue;

      final hostname = cols[0].trim();
      final ip = cols[1].trim();
      final score = int.tryParse(cols[2].trim()) ?? 0;
      final ping = int.tryParse(cols[3].trim()) ?? 0;
      final speed = int.tryParse(cols[4].trim()) ?? 0;
      final countryLong = cols[5].trim();
      final countryShort = cols[6].trim().toUpperCase();
      final numSessions = int.tryParse(cols[7].trim()) ?? 0;
      final uptime = int.tryParse(cols[8].trim()) ?? 0;
      final configBase64 = cols[14].trim();

      if (ip.isEmpty ||
          countryLong.isEmpty ||
          countryShort.isEmpty ||
          configBase64.length < 100) {
        continue;
      }

      // Filter out dead/extremely slow nodes while keeping broad worldwide coverage.
      if (speed < 500000) continue;

      final server = VpnServer(
        id: 'vg_${countryShort}_$ip',
        hostname: hostname.isEmpty ? '$countryLong Node' : hostname,
        ip: ip,
        score: score,
        ping: ping,
        speed: speed,
        countryLong: countryLong,
        countryShort: countryShort,
        numVpnSessions: numSessions,
        uptime: uptime,
        openVpnConfigBase64: configBase64,
        username: 'vpn',
        password: 'vpn',
        isPro: false,
        isCustom: false,
      );

      // Keep the highest-quality entry per IP.
      final existing = serversByIp[ip];
      if (existing == null || server.qualityScore > existing.qualityScore) {
        serversByIp[ip] = server;
      }
    }

    final list = serversByIp.values.toList()
      ..sort((a, b) => b.qualityScore.compareTo(a.qualityScore));

    return list;
  }
}
