import '../models/subscription_plan.dart';

/// Subscription abstraction layer for VAYZEN.
///
/// Currently runs in 100% Free Launch Mode (`subscriptionsEnabled = false`).
/// When ready to launch monthly subscriptions on Google Play & Apple App Store:
/// 1. Add `purchases_flutter` (RevenueCat) or `in_app_purchase` to pubspec.yaml.
/// 2. Set `subscriptionsEnabled = true`.
/// 3. Connect `purchasePlan` and `restorePurchases` to your store product IDs.
class SubscriptionService {
  /// Toggle to `true` when you activate Google Play / App Store monthly billing.
  static const bool subscriptionsEnabled = false;

  SubscriptionTier _activeTier = SubscriptionTier.free;

  SubscriptionTier get activeTier => _activeTier;

  /// During free launch, all servers and features are unlocked for everyone.
  bool get hasProAccess =>
      !subscriptionsEnabled || _activeTier != SubscriptionTier.free;

  bool get isFreeLaunchMode => !subscriptionsEnabled;

  List<SubscriptionPlan> get availablePlans => SubscriptionPlan.defaultPlans;

  Future<void> initialize() async {
    // Future hook: Purchases.configure(PurchasesConfiguration('YOUR_KEY'));
  }

  Future<String> purchasePlan(SubscriptionPlan plan) async {
    if (!subscriptionsEnabled) {
      return 'VAYZEN is currently 100% Free! All worldwide servers are already unlocked.';
    }
    // Future hook: trigger Google Play Billing / Apple StoreKit purchase flow.
    _activeTier = plan.tier;
    return 'Subscribed to ${plan.title}.';
  }

  Future<String> restorePurchases() async {
    if (!subscriptionsEnabled) {
      return 'Free Launch Mode is active — no purchase required.';
    }
    // Future hook: restore entitlements from RevenueCat / StoreKit / Play Billing.
    return 'No previous Pro subscriptions found.';
  }
}
