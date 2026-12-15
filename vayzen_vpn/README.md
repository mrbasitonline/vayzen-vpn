# VAYZEN VPN (Android & iOS)

**VAYZEN** is a cross-platform Flutter VPN application featuring a dark cyber/shield UI, real OpenVPN 2.7 tunneling (`openvpn_flutter`), live worldwide free servers (VPNGate), real-time public IP verification, custom `.ovpn` server import, and a future-ready monthly subscription architecture.

## Features
- **Real IP Change:** Routes full device traffic through OpenVPN 2.7 with DNS leak protection (`1.1.1.1` / `8.8.8.8`) and live public IP verification on the home dashboard.
- **Worldwide Free Locations:** Automatically fetches, ranks, and caches live worldwide servers by speed and ping, with instant country search and favorites.
- **Hybrid Custom/VIP Ready:** Import your own `.ovpn` profiles (e.g., private VPS or future VIP servers) right from Settings.
- **Future Monthly Subscription Ready:** Currently runs in **100% Free Launch Mode**. Toggle `SubscriptionService.subscriptionsEnabled = true` in `lib/services/subscription_service.dart` and connect RevenueCat or Google Play / App Store billing whenever ready.
- **Zero Local Install Build:** Includes a ready-to-run GitHub Actions workflow (`.github/workflows/build.yml`) that builds your signed/installable Android APK with the VAYZEN logo automatically in the cloud.

## How to Build Your APK (Without Installing Anything)
See [`HOW_TO_BUILD_APK.md`](HOW_TO_BUILD_APK.md) for simple step-by-step instructions.
