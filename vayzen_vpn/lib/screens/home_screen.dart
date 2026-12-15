import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/vpn_provider.dart';
import '../theme/vayzen_theme.dart';
import '../widgets/connect_orb.dart';
import '../widgets/ip_status_card.dart';
import '../widgets/speed_stats_row.dart';
import 'pro_screen.dart';
import 'servers_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<VpnProvider>(
      builder: (context, vpn, _) {
        final selected = vpn.selectedServer;
        final statusColor = vpn.isConnected
            ? VayzenTheme.connectedGreen
            : vpn.isConnecting
                ? VayzenTheme.cyanAccent
                : VayzenTheme.textSecondary;

        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.35),
                radius: 1.25,
                colors: [
                  vpn.isConnected
                      ? const Color(0xFF0A2E2A)
                      : const Color(0xFF171342),
                  VayzenTheme.bgDeep,
                ],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  children: [
                    // Top App Header
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.asset(
                            'assets/images/vayzen_logo.jpg',
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'VAYZEN',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2.6,
                                color: VayzenTheme.textPrimary,
                              ),
                            ),
                            Text(
                              'FREE WORLDWIDE VPN',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                                color: VayzenTheme.cyanAccent,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Future-ready Pro badge button
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const ProScreen()),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              gradient: VayzenTheme.brandGradient,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: VayzenTheme.purplePrimary
                                      .withValues(alpha: 0.35),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.workspace_premium_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'FREE',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
                            ),
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: VayzenTheme.bgSurface,
                            side: const BorderSide(
                              color: VayzenTheme.borderSubtle,
                            ),
                          ),
                          icon: const Icon(
                            Icons.tune_rounded,
                            color: VayzenTheme.textPrimary,
                            size: 20,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Live IP Verification Card
                    IpStatusCard(
                      ipInfo: vpn.ipInfo,
                      isConnected: vpn.isConnected,
                      isRefreshing: vpn.isRefreshingIp,
                      onRefresh: vpn.refreshIp,
                    ),

                    const SizedBox(height: 26),

                    // Connection Stage Pill + Timer
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            vpn.isConnected
                                ? Icons.shield_rounded
                                : Icons.shield_outlined,
                            size: 15,
                            color: statusColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            vpn.stageLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      vpn.formattedDuration,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.2,
                        color: VayzenTheme.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Glowing Shield Connect Orb
                    ConnectOrb(
                      isConnected: vpn.isConnected,
                      isConnecting: vpn.isConnecting,
                      isBusy: vpn.isBusy,
                      onTap: vpn.toggleConnection,
                    ),

                    const SizedBox(height: 18),

                    // Error notification banner if connection fails
                    if (vpn.errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: VayzenTheme.dangerRed.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: VayzenTheme.dangerRed.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: VayzenTheme.dangerRed,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                vpn.errorMessage!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: VayzenTheme.textPrimary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: vpn.connectToFastest,
                              child: const Text(
                                'Try Fastest',
                                style: TextStyle(
                                  color: VayzenTheme.cyanAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Selected Worldwide Location Selector Card
                    GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ServersScreen(),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          gradient: VayzenTheme.cardGradient,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: VayzenTheme.purplePrimary.withValues(
                              alpha: 0.4,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: VayzenTheme.bgElevated,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                selected?.flagEmoji ?? '🌍',
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    vpn.isLoadingServers && selected == null
                                        ? 'Loading Worldwide Nodes...'
                                        : (selected?.countryLong ??
                                            'Select Location'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: VayzenTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    selected != null
                                        ? '${selected.formattedSpeed}  •  ${selected.formattedPing}  •  ${vpn.countryCount} Countries'
                                        : 'Tap to explore worldwide locations',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: VayzenTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: VayzenTheme.purplePrimary.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'CHANGE',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: VayzenTheme.purpleGlow,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 16,
                                    color: VayzenTheme.purpleGlow,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Live Download / Upload Speed Stats
                    SpeedStatsRow(
                      downloadSpeed: vpn.downloadSpeedLabel,
                      uploadSpeed: vpn.uploadSpeedLabel,
                      totalDownload: vpn.totalDownloadLabel,
                      totalUpload: vpn.totalUploadLabel,
                    ),

                    const SizedBox(height: 14),

                    // Quick Smart Connect Action Bar
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: vpn.isBusy ? null : vpn.connectToFastest,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(
                            color: VayzenTheme.borderSubtle,
                          ),
                          backgroundColor: VayzenTheme.bgSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(
                          Icons.bolt_rounded,
                          color: VayzenTheme.cyanAccent,
                        ),
                        label: const Text(
                          'SMART CONNECT FASTEST SERVER',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: VayzenTheme.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
