#!/usr/bin/env python3
"""
Configures freshly generated Flutter android/ and ios/ platform folders
for VAYZEN VPN (openvpn_flutter 2.x, custom app name, launcher icons, permissions).
Safe to run multiple times (idempotent).
"""

import os
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def ensure_png_icon() -> None:
    jpg_path = ROOT / "assets" / "icon" / "vayzen_logo.jpg"
    png_path = ROOT / "assets" / "icon" / "vayzen_logo.png"

    if png_path.exists():
        print("[VAYZEN] Icon PNG already exists.")
        return

    if not jpg_path.exists():
        print("[VAYZEN] Warning: assets/icon/vayzen_logo.jpg not found.")
        return

    # Try Pillow first
    try:
        from PIL import Image  # type: ignore

        with Image.open(jpg_path) as img:
            img.convert("RGBA").save(png_path, "PNG")
        print("[VAYZEN] Converted vayzen_logo.jpg -> vayzen_logo.png via Pillow.")
        return
    except Exception:
        pass

    # Try ImageMagick (preinstalled on Ubuntu/macOS GitHub runners)
    for cmd in ("magick", "convert"):
        if shutil.which(cmd):
            args = [cmd, str(jpg_path), str(png_path)]
            res = subprocess.run(args, capture_output=True, text=True)
            if res.returncode == 0 and png_path.exists():
                print(f"[VAYZEN] Converted vayzen_logo.jpg -> vayzen_logo.png via {cmd}.")
                return

    # Fallback: update flutter_launcher_icons.yaml to use .jpg directly
    cfg = ROOT / "flutter_launcher_icons.yaml"
    if cfg.exists():
        text = cfg.read_text(encoding="utf-8")
        text = text.replace("vayzen_logo.png", "vayzen_logo.jpg")
        cfg.write_text(text, encoding="utf-8")
        print("[VAYZEN] Configured flutter_launcher_icons.yaml to use vayzen_logo.jpg directly.")


def configure_android_gradle() -> None:
    kts_file = ROOT / "android" / "app" / "build.gradle.kts"
    groovy_file = ROOT / "android" / "app" / "build.gradle"

    if kts_file.exists():
        text = kts_file.read_text(encoding="utf-8")
        text = re.sub(
            r'applicationId\s*=\s*"[^"]+"',
            'applicationId = "com.vayzen.vpn"',
            text,
        )
        text = re.sub(
            r"minSdk\s*=\s*[^\n]+",
            "minSdk = 24",
            text,
        )
        if "useLegacyPackaging" not in text:
            packaging_block = """
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
"""
            text = re.sub(
                r"(android\s*\{)",
                r"\1" + packaging_block,
                text,
                count=1,
            )
        kts_file.write_text(text, encoding="utf-8")
        print("[VAYZEN] Configured android/app/build.gradle.kts.")
    elif groovy_file.exists():
        text = groovy_file.read_text(encoding="utf-8")
        text = re.sub(
            r'applicationId\s+["\'][^"\']+["\']',
            'applicationId "com.vayzen.vpn"',
            text,
        )
        text = re.sub(
            r"minSdk(?:Version)?\s+[^\n]+",
            "minSdk = 24",
            text,
        )
        if "useLegacyPackaging" not in text:
            packaging_block = """
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
"""
            text = re.sub(
                r"(android\s*\{)",
                r"\1" + packaging_block,
                text,
                count=1,
            )
        groovy_file.write_text(text, encoding="utf-8")
        print("[VAYZEN] Configured android/app/build.gradle.")
    else:
        print("[VAYZEN] Android Gradle file not found (run flutter create first).")


def configure_android_manifest() -> None:
    manifest = ROOT / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    if not manifest.exists():
        print("[VAYZEN] AndroidManifest.xml not found.")
        return

    text = manifest.read_text(encoding="utf-8")

    # Set display app name to VAYZEN
    text = re.sub(
        r'android:label="[^"]*"',
        'android:label="VAYZEN"',
        text,
        count=1,
    )

    # Ensure required permissions exist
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

    # Ensure native OpenVPN binaries extract & HTTP fallback mirror works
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
        print("[VAYZEN] ios/Runner/Info.plist not found.")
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


def main() -> None:
    os.chdir(ROOT)
    ensure_png_icon()
    configure_android_gradle()
    configure_android_manifest()
    configure_ios_plist()
    print("[VAYZEN] Native configuration complete.")


if __name__ == "__main__":
    main()
