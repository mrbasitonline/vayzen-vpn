import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/vpn_server.dart';

class StorageService {
  static const _keyCachedServers = 'vayzen_cached_servers_v1';
  static const _keyCustomServers = 'vayzen_custom_servers_v1';
  static const _keyFavorites = 'vayzen_favorite_ids_v1';
  static const _keySelectedServerId = 'vayzen_selected_server_id_v1';
  static const _keyAutoFastest = 'vayzen_auto_fastest_v1';

  Future<List<VpnServer>> loadCachedServers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCachedServers);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => VpnServer.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedServers(List<VpnServer> servers) async {
    final prefs = await SharedPreferences.getInstance();
    // Cache top 80 servers to keep storage fast and compact.
    final trimmed = servers.take(80).map((s) => s.toJson()).toList();
    await prefs.setString(_keyCachedServers, jsonEncode(trimmed));
  }

  Future<List<VpnServer>> loadCustomServers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCustomServers);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => VpnServer.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCustomServers(List<VpnServer> servers) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyCustomServers,
      jsonEncode(servers.map((s) => s.toJson()).toList()),
    );
  }

  Future<Set<String>> loadFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_keyFavorites) ?? const []).toSet();
  }

  Future<void> saveFavoriteIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyFavorites, ids.toList());
  }

  Future<String?> loadSelectedServerId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keySelectedServerId);
  }

  Future<void> saveSelectedServerId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySelectedServerId, id);
  }

  Future<bool> loadAutoFastest() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyAutoFastest) ?? true;
  }

  Future<void> saveAutoFastest(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAutoFastest, enabled);
  }
}
