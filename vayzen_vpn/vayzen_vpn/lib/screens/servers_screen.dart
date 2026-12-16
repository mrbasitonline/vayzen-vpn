import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/vpn_provider.dart';
import '../theme/vayzen_theme.dart';
import '../widgets/servers_panel.dart';

class ServersScreen extends StatelessWidget {
  const ServersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('WORLDWIDE LOCATIONS'),
        actions: [
          IconButton(
            onPressed: vpn.isLoadingServers
                ? null
                : () => vpn.refreshServers(silent: false),
            tooltip: 'Refresh Worldwide Servers',
            icon: vpn.isLoadingServers
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: VayzenTheme.cyanAccent,
                    ),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ServersPanel(
        onServerChosen: () => Navigator.of(context).pop(),
      ),
    );
  }
}
