import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/vayzen_theme.dart';

class ConnectOrb extends StatefulWidget {
  final bool isConnected;
  final bool isConnecting;
  final bool isBusy;
  final VoidCallback onTap;

  const ConnectOrb({
    super.key,
    required this.isConnected,
    required this.isConnecting,
    required this.isBusy,
    required this.onTap,
  });

  @override
  State<ConnectOrb> createState() => _ConnectOrbState();
}

class _ConnectOrbState extends State<ConnectOrb> with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeGradient = widget.isConnected
        ? VayzenTheme.connectedGradient
        : widget.isConnecting
            ? VayzenTheme.connectingGradient
            : VayzenTheme.brandGradient;

    final glowColor = widget.isConnected
        ? VayzenTheme.connectedGreen
        : widget.isConnecting
            ? VayzenTheme.cyanAccent
            : VayzenTheme.purplePrimary;

    return GestureDetector(
      onTap: widget.isBusy ? null : widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseController, _spinController]),
        builder: (context, _) {
          final pulse = _pulseController.value;
          final outerScale = 1.0 + (pulse * 0.08);
          final glowSpread = widget.isConnected ? 18.0 + (pulse * 12) : 10.0 + (pulse * 8);

          return SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer ambient pulse halo
                Transform.scale(
                  scale: outerScale,
                  child: Container(
                    width: 204,
                    height: 204,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: glowColor.withValues(alpha: 0.07 + pulse * 0.05),
                      border: Border.all(
                        color: glowColor.withValues(alpha: 0.22 + pulse * 0.12),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),

                // Rotating orbital ring when connecting or connected
                if (widget.isConnecting || widget.isConnected)
                  Transform.rotate(
                    angle: _spinController.value * 2 * math.pi,
                    child: CustomPaint(
                      size: const Size(184, 184),
                      painter: _OrbitRingPainter(
                        color: glowColor,
                        isConnecting: widget.isConnecting,
                      ),
                    ),
                  ),

                // Inner main shield button
                Container(
                  width: 154,
                  height: 154,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: activeGradient,
                    boxShadow: [
                      BoxShadow(
                        color: glowColor.withValues(alpha: 0.45),
                        blurRadius: 32,
                        spreadRadius: glowSpread * 0.25,
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: VayzenTheme.bgDeep.withValues(alpha: 0.88),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.isConnecting)
                            SizedBox(
                              width: 40,
                              height: 40,
                              child: CircularProgressIndicator(
                                strokeWidth: 3.2,
                                valueColor: AlwaysStoppedAnimation<Color>(glowColor),
                              ),
                            )
                          else
                            Icon(
                              widget.isConnected
                                  ? Icons.verified_user_rounded
                                  : Icons.power_settings_new_rounded,
                              size: 46,
                              color: widget.isConnected
                                  ? VayzenTheme.connectedGreen
                                  : VayzenTheme.textPrimary,
                            ),
                          const SizedBox(height: 8),
                          Text(
                            widget.isConnected
                                ? 'DISCONNECT'
                                : widget.isConnecting
                                    ? 'SECURING'
                                    : 'TAP TO CONNECT',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              color: widget.isConnected
                                  ? VayzenTheme.connectedGreen
                                  : VayzenTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OrbitRingPainter extends CustomPainter {
  final Color color;
  final bool isConnecting;

  _OrbitRingPainter({required this.color, required this.isConnecting});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isConnecting ? 3.5 : 2.0
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.85),
          VayzenTheme.textPrimary.withValues(alpha: 0.9),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.35, 0.5, 0.75],
      ).createShader(rect);

    canvas.drawArc(
      rect.deflate(2),
      0,
      math.pi * 1.45,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitRingPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.isConnecting != isConnecting;
}
