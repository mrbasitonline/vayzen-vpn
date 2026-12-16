import 'package:flutter/material.dart';
import '../theme/vayzen_theme.dart';

class SpeedStatsRow extends StatelessWidget {
  final String downloadSpeed;
  final String uploadSpeed;
  final String totalDownload;
  final String totalUpload;

  const SpeedStatsRow({
    super.key,
    required this.downloadSpeed,
    required this.uploadSpeed,
    required this.totalDownload,
    required this.totalUpload,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.arrow_downward_rounded,
            accent: VayzenTheme.cyanAccent,
            label: 'DOWNLOAD',
            speed: downloadSpeed,
            total: totalDownload,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.arrow_upward_rounded,
            accent: VayzenTheme.purpleGlow,
            label: 'UPLOAD',
            speed: uploadSpeed,
            total: totalUpload,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String label;
  final String speed;
  final String total;

  const _StatCard({
    required this.icon,
    required this.accent,
    required this.label,
    required this.speed,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: VayzenTheme.cardGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VayzenTheme.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: VayzenTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  speed,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: VayzenTheme.textPrimary,
                  ),
                ),
                Text(
                  'Total: $total',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: VayzenTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
