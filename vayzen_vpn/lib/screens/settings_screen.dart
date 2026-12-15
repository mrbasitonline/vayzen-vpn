import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/vpn_provider.dart';
import '../theme/vayzen_theme.dart';
import 'pro_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<VpnProvider>(
      builder: (context, vpn, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('SETTINGS')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _SectionTitle('CONNECTION'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      value: vpn.autoFastest,
                      onChanged: vpn.setAutoFastest,
                      activeTrackColor: VayzenTheme.purplePrimary,
                      thumbColor: const WidgetStatePropertyAll(Colors.white),
                      title: const Text(
                        'Smart Fastest Routing',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Automatically rank worldwide servers by speed & low ping',
                        style: TextStyle(
                          fontSize: 12,
                          color: VayzenTheme.textSecondary,
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: VayzenTheme.borderSubtle),
                    ListTile(
                      leading: const Icon(
                        Icons.add_circle_outline_rounded,
                        color: VayzenTheme.cyanAccent,
                      ),
                      title: const Text(
                        'Import Custom .ovpn Server',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Add your own private VPS or future VIP OpenVPN node',
                        style: TextStyle(
                          fontSize: 12,
                          color: VayzenTheme.textSecondary,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showAddCustomServerSheet(context, vpn),
                    ),
                    const Divider(height: 1, color: VayzenTheme.borderSubtle),
                    ListTile(
                      leading: const Icon(
                        Icons.sync_rounded,
                        color: VayzenTheme.purpleGlow,
                      ),
                      title: const Text(
                        'Refresh Worldwide Directory',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${vpn.allServers.length} active nodes across ${vpn.countryCount} countries',
                        style: const TextStyle(
                          fontSize: 12,
                          color: VayzenTheme.textSecondary,
                        ),
                      ),
                      onTap: () async {
                        await vpn.refreshServers(silent: false);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Updated ${vpn.allServers.length} worldwide nodes.',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('PLAN & SUBSCRIPTION'),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.workspace_premium_rounded,
                    color: VayzenTheme.purpleGlow,
                  ),
                  title: const Text(
                    'VAYZEN Pro Plans',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    vpn.subscriptionService.isFreeLaunchMode
                        ? 'Free Launch Mode Active • Monthly Pro ready'
                        : 'Manage your Pro subscription',
                    style: const TextStyle(
                      fontSize: 12,
                      color: VayzenTheme.textSecondary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('DIAGNOSTICS'),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.terminal_rounded,
                    color: VayzenTheme.connectedGreen,
                  ),
                  title: const Text(
                    'Connection Logs',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${vpn.logs.length} recent OpenVPN engine events',
                    style: const TextStyle(
                      fontSize: 12,
                      color: VayzenTheme.textSecondary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showLogsDialog(context, vpn),
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('ABOUT VAYZEN'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/vayzen_logo.jpg',
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'VAYZEN VPN v1.0.0',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'OpenVPN 2.7 • OpenSSL 3.5 • AES-256 Tunnel\nAndroid & iOS Cross-Platform Edition',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: VayzenTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddCustomServerSheet(BuildContext context, VpnProvider vpn) {
    final nameCtrl = TextEditingController();
    final countryCtrl = TextEditingController(text: 'US');
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final configCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: VayzenTheme.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Import Custom .ovpn Server',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Paste your OpenVPN configuration from your own VPS or VIP server.',
                  style: TextStyle(
                    fontSize: 12,
                    color: VayzenTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Server Name',
                          hintText: 'e.g. UK London VIP',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: countryCtrl,
                        maxLength: 2,
                        decoration: const InputDecoration(
                          labelText: 'Code',
                          counterText: '',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: userCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Username (Optional)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: passCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password (Optional)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: configCtrl,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: '.ovpn Config Content',
                    hintText: 'client\ndev tun\nproto udp\nremote ...',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: VayzenTheme.brandGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ElevatedButton(
                      onPressed: () async {
                        final err = await vpn.addCustomServer(
                          name: nameCtrl.text,
                          countryCode: countryCtrl.text,
                          ovpnConfig: configCtrl.text,
                          username: userCtrl.text,
                          password: passCtrl.text,
                        );
                        if (!sheetCtx.mounted) return;
                        if (err != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(err)),
                          );
                        } else {
                          Navigator.of(sheetCtx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Custom server saved and selected!',
                              ),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'SAVE CUSTOM SERVER',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLogsDialog(BuildContext context, VpnProvider vpn) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: VayzenTheme.bgSurface,
        title: const Text('VAYZEN Engine Logs'),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: vpn.logs.isEmpty
              ? const Center(
                  child: Text(
                    'No connection logs yet.',
                    style: TextStyle(color: VayzenTheme.textSecondary),
                  ),
                )
              : ListView.builder(
                  itemCount: vpn.logs.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      vpn.logs[i],
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: VayzenTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
          color: VayzenTheme.cyanAccent,
        ),
      ),
    );
  }
}
