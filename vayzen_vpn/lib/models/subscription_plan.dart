enum SubscriptionTier {
  free,
  proMonthly,
  proYearly,
}

class SubscriptionPlan {
  final String id;
  final SubscriptionTier tier;
  final String title;
  final String priceLabel;
  final String periodLabel;
  final String? badge;
  final List<String> features;

  const SubscriptionPlan({
    required this.id,
    required this.tier,
    required this.title,
    required this.priceLabel,
    required this.periodLabel,
    this.badge,
    required this.features,
  });

  static const List<SubscriptionPlan> defaultPlans = [
    SubscriptionPlan(
      id: 'vayzen_pro_monthly',
      tier: SubscriptionTier.proMonthly,
      title: 'VAYZEN Pro Monthly',
      priceLabel: '\$4.99',
      periodLabel: '/ month',
      badge: 'FLEXIBLE',
      features: [
        'Dedicated high-speed WireGuard & OpenVPN nodes',
        'Ultra-low ping gaming & HD streaming locations',
        'Zero ads & priority worldwide routing',
        'Connect up to 5 devices (Android & iOS)',
      ],
    ),
    SubscriptionPlan(
      id: 'vayzen_pro_yearly',
      tier: SubscriptionTier.proYearly,
      title: 'VAYZEN Pro Annual',
      priceLabel: '\$39.99',
      periodLabel: '/ year',
      badge: 'SAVE 33%',
      features: [
        'All Pro Monthly features included',
        'Fastest VIP servers in 50+ countries',
        'Priority 24/7 support & early feature access',
        'Cancel anytime via Google Play or App Store',
      ],
    ),
  ];
}
