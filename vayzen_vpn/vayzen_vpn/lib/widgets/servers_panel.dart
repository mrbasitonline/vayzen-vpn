import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/vpn_server.dart';
import '../providers/vpn_provider.dart';
import '../theme/vayzen_theme.dart';
import 'server_tile.dart';

enum _ServerFilter { all, fastest, favorites, custom }

/// Reusable Worldwide Locations browser used inside both the mobile ServersScreen
/// and the right-hand pane of the Windows/Laptop 2-column desktop layout.
class ServersPanel extends StatefulWidget {
  final VoidCallback? onServerChosen;
  final bool showHeaderBar;

  const ServersPanel({
    super.key,
    this.onServerChosen,
    this.showHeaderBar = false,
  });

  @override
  State<ServersPanel> createState() => _ServersPanelState();
}

class _ServersPanelState extends State<ServersPanel> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  _ServerFilter _filter = _ServerFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<VpnServer> _filteredServers(VpnProvider vpn) {
    Iterable<VpnServer> list = vpn.allServers;

    switch (_filter) {
      case _ServerFilter.all:
        break;
      case _ServerFilter.fastest:
        list = [...list]..sort((a, b) => b.speed.compareTo(a.speed));
        list = list.take(25);
        break;
      case _ServerFilter.favorites:
        list = list.where((s) => vpn.favoriteIds.contains(s.id));
        break;
      case _ServerFilter.custom:
        list = list.where((s) => s.isCustom);
        break;
    }

    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      list = list.where(
        (s) =>
            s.countryLong.toLowerCase().contains(q) ||
            s.countryShort.toLowerCase().contains(q) ||
            s.ip.toLowerCase().contains(q) ||
            s.hostname.toLowerCase().contains(q),
      );
    }

    return list.toList();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<VpnProvider>(
      builder: (context, vpn, _) {
        final servers = _filteredServers(vpn);

        return Column(
          children: [
            if (widget.showHeaderBar)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.public_rounded,
                      color: VayzenTheme.cyanAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'WORLDWIDE LOCATIONS',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: VayzenTheme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${vpn.countryCount} Countries',
                      style: const TextStyle(
                        fontSize: 12,
                        color: VayzenTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: vpn.isLoadingServers
                          ? null
                          : () => vpn.refreshServers(silent: false),
                      tooltip: 'Refresh Worldwide Servers',
                      icon: vpn.isLoadingServers
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: VayzenTheme.cyanAccent,
                              ),
                            )
                          : const Icon(
                              Icons.refresh_rounded,
                              size: 20,
                              color: VayzenTheme.textSecondary,
                            ),
                    ),
                  ],
                ),
              ),

            // Search box
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search country, code (US, JP, DE) or IP...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: VayzenTheme.textSecondary,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                ),
              ),
            ),

            // Filter Chips
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _FilterChipItem(
                    label: 'All (${vpn.allServers.length})',
                    selected: _filter == _ServerFilter.all,
                    onTap: () => setState(() => _filter = _ServerFilter.all),
                  ),
                  _FilterChipItem(
                    label: 'Fastest',
                    selected: _filter == _ServerFilter.fastest,
                    onTap: () =>
                        setState(() => _filter = _ServerFilter.fastest),
                  ),
                  _FilterChipItem(
                    label: 'Favorites (${vpn.favoriteIds.length})',
                    selected: _filter == _ServerFilter.favorites,
                    onTap: () =>
                        setState(() => _filter = _ServerFilter.favorites),
                  ),
                  _FilterChipItem(
                    label: 'Custom (${vpn.customServers.length})',
                    selected: _filter == _ServerFilter.custom,
                    onTap: () =>
                        setState(() => _filter = _ServerFilter.custom),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Smart Fastest Banner
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () {
                  vpn.connectToFastest();
                  widget.onServerChosen?.call();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: VayzenTheme.brandGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.bolt_rounded, color: Colors.white),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Auto Fastest Worldwide Node',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              '${vpn.countryCount} countries online • Best speed & ping',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Server List
            Expanded(
              child: RefreshIndicator(
                color: VayzenTheme.purpleGlow,
                backgroundColor: VayzenTheme.bgSurface,
                onRefresh: () => vpn.refreshServers(silent: false),
                child: vpn.isLoadingServers && servers.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                              color: VayzenTheme.purpleGlow,
                            ),
                            SizedBox(height: 14),
                            Text(
                              'Fetching live worldwide servers...',
                              style: TextStyle(
                                color: VayzenTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : servers.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height:
                                    MediaQuery.of(context).size.height * 0.35,
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.public_off_rounded,
                                        size: 48,
                                        color: VayzenTheme.textMuted,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        _filter == _ServerFilter.custom
                                            ? 'No custom servers added yet.\nAdd your own .ovpn profile in Settings.'
                                            : 'No matching servers found.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: VayzenTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            itemCount: servers.length,
                            itemBuilder: (context, index) {
                              final server = servers[index];
                              return ServerTile(
                                server: server,
                                isSelected: vpn.selectedServer?.id == server.id,
                                isFavorite: vpn.favoriteIds.contains(server.id),
                                onToggleFavorite: () =>
                                    vpn.toggleFavorite(server.id),
                                onDelete: server.isCustom
                                    ? () => vpn.removeCustomServer(server.id)
                                    : null,
                                onTap: () {
                                  vpn.selectServer(server, connectNow: true);
                                  widget.onServerChosen?.call();
                                },
                              );
                            },
                          ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected ? VayzenTheme.brandGradient : null,
          color: selected ? null : VayzenTheme.bgSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.transparent : VayzenTheme.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : VayzenTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
