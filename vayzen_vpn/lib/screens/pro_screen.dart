import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/vpn_provider.dart';
import '../theme/vayzen_theme.dart';

class ProScreen extends StatefulWidget {
  const ProScreen({super.key});

  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final vpn = context.watch<VpnProvider>();
    final sub = vpn.subscriptionService;
    final plans = sub.availablePlans;
    final selectedPlan = plans[_selectedIndex];

    return Scaffold(
      appBar: AppBar(title: const Text('VAYZEN PRO')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          // Brand Hero
          Center(
            child: Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: VayzenTheme.purplePrimary.withValues(alpha: 0.45),
                    blurRadius: 28,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/images/vayzen_logo.jpg',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'VAYZEN Free Launch Access',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: VayzenTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: VayzenTheme.connectedGreen.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: VayzenTheme.connectedGreen.withValues(alpha: 0.45),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.celebration_rounded,
                  color: VayzenTheme.connectedGreen,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'All worldwide locations are currently 100% FREE. Monthly Pro plans are pre-configured and ready whenever you decide to enable subscriptions.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: VayzenTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Plan Selector Cards
          ...List.generate(plans.length, (index) {
            final plan = plans[index];
            final isSelected = index == _selectedIndex;
            return GestureDetector(
              onTap: () => setState(() => _selectedIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? LinearGradient(
                          colors: [
                            VayzenTheme.purplePrimary.withValues(alpha: 0.24),
                            VayzenTheme.bluePrimary.withValues(alpha: 0.16),
                          ],
                        )
                      : VayzenTheme.cardGradient,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSelected
                        ? VayzenTheme.purpleGlow
                        : VayzenTheme.borderSubtle,
                    width: isSelected ? 1.6 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: isSelected
                          ? VayzenTheme.purpleGlow
                          : VayzenTheme.textMuted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                plan.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: VayzenTheme.textPrimary,
                                ),
                              ),
                              if (plan.badge != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: VayzenTheme.brandGradient,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    plan.badge!,
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            sub.isFreeLaunchMode
                                ? 'Planned future tier (Free right now)'
                                : 'Auto-renews • Cancel anytime',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: VayzenTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          plan.priceLabel,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: VayzenTheme.textPrimary,
                          ),
                        ),
                        Text(
                          plan.periodLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            color: VayzenTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 12),

          // Feature Breakdown
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: VayzenTheme.cardGradient,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: VayzenTheme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'INCLUDED IN VAYZEN PRO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                    color: VayzenTheme.cyanAccent,
                  ),
                ),
                const SizedBox(height: 12),
                ...selectedPlan.features.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: VayzenTheme.connectedGreen,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            f,
                            style: const TextStyle(
                              fontSize: 13,
                              color: VayzenTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Action Button
          SizedBox(
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: VayzenTheme.brandGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: ElevatedButton(
                onPressed: () async {
                  final msg = await sub.purchasePlan(selectedPlan);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg)),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  sub.isFreeLaunchMode
                      ? 'ENJOY 100% FREE ACCESS NOW'
                      : 'SUBSCRIBE TO ${selectedPlan.title.toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          Center(
            child: TextButton(
              onPressed: () async {
                final msg = await sub.restorePurchases();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(msg)),
                );
              },
              child: const Text(
                'Restore Purchases',
                style: TextStyle(color: VayzenTheme.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
