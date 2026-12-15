import 'package:flutter/material.dart';
import '../models/vpn_server.dart';
import '../theme/vayzen_theme.dart';

class ServerTile extends StatelessWidget {
  final VpnServer server;
  final bool isSelected;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onDelete;

  const ServerTile({
    super.key,
    required this.server,
    required this.isSelected,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bars = server.signalBars;
    final pingColor = bars >= 3
        ? VayzenTheme.connectedGreen
        : bars == 2
            ? VayzenTheme.warningAmber
            : VayzenTheme.dangerRed;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    VayzenTheme.purplePrimary.withValues(alpha: 0.22),
                    VayzenTheme.bluePrimary.withValues(alpha: 0.14),
                  ],
                )
              : VayzenTheme.cardGradient,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? VayzenTheme.purplePrimary
                : VayzenTheme.borderSubtle,
            width: isSelected ? 1.5 : 1,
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
              ),
              child: Text(
                server.flagEmoji,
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
                      Flexible(
                        child: Text(
                          server.countryLong,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: VayzenTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _Badge(
                        text: server.isCustom
                            ? 'CUSTOM'
                            : server.isPro
                                ? 'PRO'
                                : 'FREE',
                        color: server.isCustom
                            ? VayzenTheme.cyanAccent
                            : server.isPro
                                ? VayzenTheme.purpleGlow
                                : VayzenTheme.connectedGreen,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${server.ip}  •  ${server.formattedSpeed}',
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
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _SignalBars(bars: bars, color: pingColor),
                const SizedBox(height: 4),
                Text(
                  server.formattedPing,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: pingColor,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: VayzenTheme.dangerRed,
                ),
              )
            else
              IconButton(
                onPressed: onToggleFavorite,
                icon: Icon(
                  isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 22,
                  color: isFavorite
                      ? VayzenTheme.warningAmber
                      : VayzenTheme.textMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;

  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: color,
        ),
      ),
    );
  }
}

class _SignalBars extends StatelessWidget {
  final int bars;
  final Color color;

  const _SignalBars({required this.bars, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (index) {
        final active = index < bars;
        return Container(
          width: 3.5,
          height: 6.0 + (index * 3.5),
          margin: const EdgeInsets.only(left: 2),
          decoration: BoxDecoration(
            color: active ? color : VayzenTheme.borderSubtle,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}
