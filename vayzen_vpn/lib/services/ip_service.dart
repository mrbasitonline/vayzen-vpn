import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/ip_info.dart';

/// Fetches the device's live public IP and geolocation to verify
/// real IP address changes when connected to VAYZEN VPN.
class IpService {
  Future<IpInfo> fetchCurrentIp() async {
    // Primary: ipwho.is (fast, free, HTTPS, includes country/city/ISP)
    try {
      final res = await http
          .get(Uri.parse('https://ipwho.is/'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (data['success'] != false && (data['ip'] as String?)?.isNotEmpty == true) {
          final connection = data['connection'] as Map<String, dynamic>?;
          return IpInfo(
            ip: (data['ip'] ?? '').toString(),
            country: (data['country'] ?? 'Unknown').toString(),
            countryCode: (data['country_code'] ?? '').toString(),
            city: (data['city'] ?? '').toString(),
            isp: (connection?['isp'] ?? connection?['org'] ?? '').toString(),
          );
        }
      }
    } catch (_) {
      // Fall through to secondary endpoint.
    }

    // Secondary: ipapi.co
    try {
      final res = await http
          .get(Uri.parse('https://ipapi.co/json/'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if ((data['ip'] as String?)?.isNotEmpty == true) {
          return IpInfo(
            ip: (data['ip'] ?? '').toString(),
            country: (data['country_name'] ?? 'Unknown').toString(),
            countryCode: (data['country_code'] ?? '').toString(),
            city: (data['city'] ?? '').toString(),
            isp: (data['org'] ?? '').toString(),
          );
        }
      }
    } catch (_) {
      // Fall through to tertiary IP-only endpoint.
    }

    // Tertiary: api.ipify.org
    try {
      final res = await http
          .get(Uri.parse('https://api.ipify.org?format=json'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return IpInfo(
          ip: (data['ip'] ?? 'Unavailable').toString(),
          country: 'Connected Network',
          countryCode: '',
          city: '',
          isp: '',
        );
      }
    } catch (_) {
      // Ignore and return unknown.
    }

    return const IpInfo(
      ip: 'Offline / Checking',
      country: 'Unable to detect IP',
      countryCode: '',
      city: '',
      isp: '',
    );
  }
}
