import 'package:flutter/material.dart';
import '../models/ip_info.dart';
import '../theme/vayzen_theme.dart';

class IpStatusCard extends StatelessWidget {
  final IpInfo ipInfo;
  final bool isConnected;
  final bool isRefreshing;
  final VoidCallback onRefresh;

  const IpStatusCard({
    super.key,
    required this.ipInfo,
    required this.isConnected,
    required this.isRefreshing,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor =
        isConnected ? VayzenTheme.connectedGreen : VayzenTheme.warningAmber;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: VayzenTheme.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isConnected
              ? VayzenTheme.connectedGreen.withValues(alpha: 0.45)
              : VayzenTheme.borderSubtle,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: VayzenTheme.bgElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: VayzenTheme.borderSubtle),
            ),
            child: Text(
              ipInfo.flagEmoji,
              style: const TextStyle(fontSize: 22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isConnected ? 'VIRTUAL IP ACTIVE' : 'EXPOSED IP',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  ipInfo.ip,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: VayzenTheme.textPrimary,
                    letterSpacing: 0.4,
                  ),
                ),
                Text(
                  ipInfo.locationLabel,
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
          IconButton(
            onPressed: isRefreshing ? null : onRefresh,
            tooltip: 'Refresh IP',
            icon: isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: VayzenTheme.cyanAccent,
                    ),
                  )
                : const Icon(
                    Icons.refresh_rounded,
                    color: VayzenTheme.textSecondary,
                  ),
          ),
        ],
      ),
    );
  }
}
