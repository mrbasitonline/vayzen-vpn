import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/vayzen_theme.dart';

/// Displays native color flag emojis on Android/iOS, and a vibrant neon cyber
/// ISO badge on Windows (where Segoe UI Emoji omits color country flags).
class CountryBadge extends StatelessWidget {
  final String countryCode;
  final String flagEmoji;
  final double size;

  const CountryBadge({
    super.key,
    required this.countryCode,
    required this.flagEmoji,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final code = countryCode.trim().toUpperCase();
    final isWindows = !kIsWeb && Platform.isWindows;

    if (!isWindows) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: VayzenTheme.bgElevated,
          borderRadius: BorderRadius.circular(size * 0.31),
          border: Border.all(color: VayzenTheme.borderSubtle),
        ),
        child: Text(
          flagEmoji,
          style: TextStyle(fontSize: size * 0.5),
        ),
      );
    }

    final colors = _gradientForCode(code);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors[0].withValues(alpha: 0.28),
            colors[1].withValues(alpha: 0.16),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.31),
        border: Border.all(color: colors[0].withValues(alpha: 0.65), width: 1.2),
      ),
      child: Text(
        code.length == 2 ? code : 'GL',
        style: TextStyle(
          fontSize: size * 0.32,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
          color: VayzenTheme.textPrimary,
        ),
      ),
    );
  }

  static List<Color> _gradientForCode(String code) {
    switch (code) {
      case 'JP':
        return const [Color(0xFFEF4444), Color(0xFFF43F5E)];
      case 'US':
        return const [Color(0xFF3B82F6), Color(0xFFEF4444)];
      case 'GB':
        return const [Color(0xFF2563EB), Color(0xFFEC4899)];
      case 'DE':
        return const [Color(0xFFF59E0B), Color(0xFFEF4444)];
      case 'PK':
        return const [Color(0xFF10B981), Color(0xFF059669)];
      case 'SG':
        return const [Color(0xFFF43F5E), Color(0xFFFB7185)];
      case 'KR':
        return const [Color(0xFF38BDF8), Color(0xFFEF4444)];
      case 'TH':
        return const [Color(0xFF6366F1), Color(0xFFEC4899)];
      case 'VN':
        return const [Color(0xFFEF4444), Color(0xFFF59E0B)];
      case 'NL':
      case 'FR':
        return const [Color(0xFF3B82F6), Color(0xFFF97316)];
      case 'CA':
        return const [Color(0xFFDC2626), Color(0xFFF87171)];
      case 'AU':
        return const [Color(0xFF0EA5E9), Color(0xFF6366F1)];
      default:
        return const [VayzenTheme.purpleGlow, VayzenTheme.bluePrimary];
    }
  }
}
