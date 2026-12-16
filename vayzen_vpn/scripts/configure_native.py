#!/usr/bin/env python3
"""
Configures freshly generated Flutter android/, ios/, and windows/ platform folders
for VAYZEN VPN (custom app name, launcher icons, UAC elevation, OpenVPN/Wintun).
Safe to run multiple times (idempotent).
"""

import argparse
import os
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

MOBILE_STUB_DART = """import '../models/vpn_state.dart';
import 'vpn_engine_adapter.dart';

/// Stubbed out during Windows-only desktop builds (Windows uses WindowsVpnEngine).
class MobileVpnEngine implements VpnEngineAdapter {
  final StageCallback onStageChanged;
  final StatusCallback onStatusChanged;
  final LogCallback onLog;

  MobileVpnEngine({
    required this.onStageChanged,
    required this.onStatusChanged,
    required this.onLog,
  });

  @override
  Future<void> initialize() async {}

  @override
  Future<void> connect({
    required String config,
    required String name,
    String? username,
    String? password,
  }) async {}

  @override
  Future<void> disconnect() async {}

  @override
  Future<String?> lastError() async => null;

  @override
  void dispose() {}
}
"""


def ensure_png_icon() -> str:
    jpg_path = ROOT / "assets" / "icon" / "vayzen_logo.jpg"
    png_path = ROOT / "assets" / "icon" / "vayzen_logo.png"

    if png_path.exists():
        print("[VAYZEN] Icon PNG already exists.")
        return "assets/icon/vayzen_logo.png"

    if not jpg_path.exists():
        print("[VAYZEN] Warning: assets/icon/vayzen_logo.jpg not found.")
        return "assets/icon/vayzen_logo.jpg"

    # Try Pillow first
    try:
        from PIL import Image  # type: ignore

        with Image.open(jpg_path) as img:
            img.convert("RGBA").save(png_path, "PNG")
        print("[VAYZEN] Converted vayzen_logo.jpg -> vayzen_logo.png via Pillow.")
        return "assets/icon/vayzen_logo.png"
    except Exception:
        pass

    # Try ImageMagick (preinstalled on Ubuntu/macOS/Windows GitHub runners)
    for cmd in ("magick", "convert"):
        if shutil.which(cmd):
            res = subprocess.run([cmd, str(jpg_path), str(png_path)], capture_output=True, text=True)
            if res.returncode == 0 and png_path.exists():
                print(f"[VAYZEN] Converted vayzen_logo.jpg -> vayzen_logo.png via {cmd}.")
                return "assets/icon/vayzen_logo.png"

    print("[VAYZEN] Using vayzen_logo.jpg directly for icons.")
    return "assets/icon/vayzen_logo.jpg"


def write_launcher_icons_yaml(icon_rel_path: str, target: str) -> None:
    has_android = (ROOT / "android").exists() and target in ("all", "android")
    has_ios = (ROOT / "ios").exists() and target in ("all", "ios", "android")
    has_windows = (ROOT / "windows").exists() and target in ("all", "windows")

    lines = [
        "flutter_launcher_icons:",
        f"  android: {'true' if has_android else 'false'}",
        f"  ios: {'true' if has_ios else 'false'}",
        f'  image_path: "{icon_rel_path}"',
    ]
    if has_android:
        lines.extend([
            "  min_sdk_android: 24",
            '  adaptive_icon_background: "#050714"',
            f'  adaptive_icon_foreground: "{icon_rel_path}"',
        ])
    if has_ios:
        lines.append("  remove_alpha_ios: true")
    if has_windows:
        lines.extend([
            "  windows:",
            "    generate: true",
            f'    image_path: "{icon_rel_path}"',
            "    icon_size: 256",
        ])

    (ROOT / "flutter_launcher_icons.yaml").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"[VAYZEN] Wrote flutter_launcher_icons.yaml (android={has_android}, ios={has_ios}, windows={has_windows}).")


def prepare_windows_only_pubspec() -> None:
    """Removes mobile-only plugins during Windows CI builds to prevent CMake registrant issues."""
    pubspec = ROOT / "pubspec.yaml"
    if pubspec.exists():
        lines = pubspec.read_text(encoding="utf-8").splitlines()
        filtered = [
            line
            for line in lines
            if not re.match(r"^\s*(openvpn_flutter|permission_handler)\s*:", line)
        ]
        pubspec.write_text("\n".join(filtered) + "\n", encoding="utf-8")
        print("[VAYZEN] Stripped mobile-only plugins from pubspec.yaml for Windows build.")

    mobile_engine = ROOT / "lib" / "services" / "mobile_vpn_engine.dart"
    if mobile_engine.exists():
        mobile_engine.write_text(MOBILE_STUB_DART, encoding="utf-8")
        print("[VAYZEN] Swapped mobile_vpn_engine.dart with Windows-safe stub.")


def configure_android_gradle() -> None:
    kts_file = ROOT / "android" / "app" / "build.gradle.kts"
    groovy_file = ROOT / "android" / "app" / "build.gradle"

    if kts_file.exists():
        text = kts_file.read_text(encoding="utf-8")
        text = re.sub(r'applicationId\s*=\s*"[^"]+"', 'applicationId = "com.vayzen.vpn"', text)
        text = re.sub(r"minSdk\s*=\s*[^\n]+", "minSdk = 24", text)
        if "useLegacyPackaging" not in text:
            packaging_block = """
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
"""
            text = re.sub(r"(android\s*\{)", r"\1" + packaging_block, text, count=1)
        kts_file.write_text(text, encoding="utf-8")
        print("[VAYZEN] Configured android/app/build.gradle.kts.")
    elif groovy_file.exists():
        text = groovy_file.read_text(encoding="utf-8")
        text = re.sub(r'applicationId\s+["\'][^"\']+["\']', 'applicationId "com.vayzen.vpn"', text)
        text = re.sub(r"minSdk(?:Version)?\s+[^\n]+", "minSdk = 24", text)
        if "useLegacyPackaging" not in text:
            packaging_block = """
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
"""
            text = re.sub(r"(android\s*\{)", r"\1" + packaging_block, text, count=1)
        groovy_file.write_text(text, encoding="utf-8")
        print("[VAYZEN] Configured android/app/build.gradle.")


def configure_android_manifest() -> None:
    manifest = ROOT / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    if not manifest.exists():
        return

    text = manifest.read_text(encoding="utf-8")
    text = re.sub(r'android:label="[^"]*"', 'android:label="VAYZEN"', text, count=1)

    permissions = [
        '<uses-permission android:name="android.permission.INTERNET"/>',
        '<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>',
        '<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>',
        '<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>',
    ]
    missing = [p for p in permissions if p.split('"')[1] not in text]
    if missing:
        block = "\n    ".join(missing) + "\n\n    <application"
        text = text.replace("<application", block, 1)

    if 'android:extractNativeLibs="true"' not in text:
        text = text.replace(
            "<application",
            '<application\n        android:extractNativeLibs="true"\n        android:usesCleartextTraffic="true"',
            1,
        )

    manifest.write_text(text, encoding="utf-8")
    print("[VAYZEN] Configured AndroidManifest.xml.")


def configure_ios_plist() -> None:
    plist = ROOT / "ios" / "Runner" / "Info.plist"
    if not plist.exists():
        return

    text = plist.read_text(encoding="utf-8")
    text = re.sub(
        r"(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)",
        r"\g<1>VAYZEN\g<2>",
        text,
    )
    text = re.sub(
        r"(<key>CFBundleName</key>\s*<string>)[^<]*(</string>)",
        r"\g<1>VAYZEN\g<2>",
        text,
    )

    if "NSAppTransportSecurity" not in text:
        ats = """\t<key>NSAppTransportSecurity</key>
\t<dict>
\t\t<key>NSAllowsArbitraryLoads</key>
\t\t<true/>
\t</dict>
</dict>"""
        idx = text.rfind("</dict>")
        if idx != -1:
            text = text[:idx] + ats + text[idx + len("</dict>") :]

    plist.write_text(text, encoding="utf-8")
    print("[VAYZEN] Configured ios/Runner/Info.plist.")


def configure_windows_native() -> None:
    win_dir = ROOT / "windows"
    if not win_dir.exists():
        return

    # 1. Rename binary output to VAYZEN.exe
    cmake = win_dir / "CMakeLists.txt"
    if cmake.exists():
        text = cmake.read_text(encoding="utf-8")
        text = re.sub(r'set\(BINARY_NAME\s+"[^"]+"\)', 'set(BINARY_NAME "VAYZEN")', text)
        cmake.write_text(text, encoding="utf-8")
        print("[VAYZEN] Set Windows binary name to VAYZEN.exe.")

    # 2. Configure desktop window title & crisp 1040x720 dimensions
    main_cpp = win_dir / "runner" / "main.cpp"
    if main_cpp.exists():
        text = main_cpp.read_text(encoding="utf-8")
        text = re.sub(r'window\.Create\(L"[^"]*"', 'window.Create(L"VAYZEN VPN"', text)
        text = re.sub(r"Win32Window::Size\s+size\(\d+,\s*\d+\);", "Win32Window::Size size(1040, 720);", text)
        main_cpp.write_text(text, encoding="utf-8")
        print("[VAYZEN] Configured Windows title & 1040x720 window size.")

    # 3. Update Runner.rc metadata
    rc_file = win_dir / "runner" / "Runner.rc"
    if rc_file.exists():
        text = rc_file.read_text(encoding="utf-8", errors="ignore")
        text = re.sub(r'VALUE "FileDescription",\s*"[^"]*"', 'VALUE "FileDescription", "VAYZEN Worldwide VPN"', text)
        text = re.sub(r'VALUE "ProductName",\s*"[^"]*"', 'VALUE "ProductName", "VAYZEN VPN"', text)
        text = re.sub(r'VALUE "CompanyName",\s*"[^"]*"', 'VALUE "CompanyName", "VAYZEN"', text)
        text = re.sub(r'VALUE "InternalName",\s*"[^"]*"', 'VALUE "InternalName", "VAYZEN"', text)
        text = re.sub(r'VALUE "OriginalFilename",\s*"[^"]*"', 'VALUE "OriginalFilename", "VAYZEN.exe"', text)
        rc_file.write_text(text, encoding="utf-8")
        print("[VAYZEN] Configured windows/runner/Runner.rc.")

    # 4. Require UAC Administrator elevation so Wintun can create VPN adapter & routes
    manifest = win_dir / "runner" / "runner.exe.manifest"
    if manifest.exists():
        text = manifest.read_text(encoding="utf-8")
        if "requireAdministrator" not in text:
            trust_block = """  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v2">
    <security>
      <requestedPrivileges>
        <requestedExecutionLevel level="requireAdministrator" uiAccess="false"/>
      </requestedPrivileges>
    </security>
  </trustInfo>
</assembly>"""
            text = text.replace("</assembly>", trust_block, 1)
            manifest.write_text(text, encoding="utf-8")
            print("[VAYZEN] Configured UAC requireAdministrator in runner.exe.manifest.")

    # 5. Ensure multi-size .ico exists as fallback before flutter_launcher_icons runs
    ico_path = win_dir / "runner" / "resources" / "app_icon.ico"
    jpg_path = ROOT / "assets" / "icon" / "vayzen_logo.jpg"
    if jpg_path.exists():
        try:
            from PIL import Image  # type: ignore

            with Image.open(jpg_path) as img:
                img.convert("RGBA").save(
                    ico_path,
                    format="ICO",
                    sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
                )
            print("[VAYZEN] Generated multi-size windows/runner/resources/app_icon.ico via Pillow.")
        except Exception:
            pass


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--target",
        choices=["all", "android", "ios", "windows"],
        default="all",
        help="Target platform to configure.",
    )
    args = parser.parse_args()

    os.chdir(ROOT)
    icon_rel_path = ensure_png_icon()
    write_launcher_icons_yaml(icon_rel_path, args.target)

    if args.target in ("all", "android"):
        configure_android_gradle()
        configure_android_manifest()

    if args.target in ("all", "ios", "android"):
        configure_ios_plist()

    if args.target in ("all", "windows"):
        if args.target == "windows":
            prepare_windows_only_pubspec()
        configure_windows_native()

    print(f"[VAYZEN] Native configuration complete (target={args.target}).")


if __name__ == "__main__":
    main()
