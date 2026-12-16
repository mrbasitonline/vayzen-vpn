# VAYZEN iOS Network Extension Setup (Xcode)

VAYZEN's Dart code is already configured for iOS (`openvpn_flutter: ^2.0.2`):
- **Bundle ID:** `com.vayzen.vpn`
- **App Group:** `group.com.vayzen.vpn`
- **Provider Bundle ID:** `com.vayzen.vpn.VPNExtension`

When you are ready to build and sign for iPhone on macOS (requires an Apple Developer account):

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Select the **Runner** target → **Signing & Capabilities**:
   - Set Bundle Identifier to `com.vayzen.vpn`
   - Add **App Groups** → check `group.com.vayzen.vpn`
   - Add **Network Extensions** → check **Packet Tunnel**
3. Go to **File → New → Target → Network Extension**:
   - Product Name: `VPNExtension`
   - Type: **Packet Tunnel**
   - Bundle Identifier: `com.vayzen.vpn.VPNExtension`
4. Add **App Groups** (`group.com.vayzen.vpn`) and **Network Extensions (Packet Tunnel)** to `VPNExtension` as well (or use `ios_extension/VPNExtension.entitlements`).
5. Follow the `openvpn_flutter` 2.x iOS Packet Tunnel delegate setup inside `VPNExtension/PacketTunnelProvider.swift`, then Archive & upload to TestFlight / App Store.
