/// Normalizes legacy OpenVPN configs (such as VPNGate profiles) for modern
/// OpenVPN 2.6/2.7 engines used by openvpn_flutter 2.x on Android and iOS.
class OvpnNormalizer {
  OvpnNormalizer._();

  static String normalize(String rawConfig) {
    final normalizedLines = <String>[];
    bool insideInlineBlock = false;
    bool hasDataCiphers = false;
    bool hasDataCiphersFallback = false;
    bool hasRedirectGateway = false;
    bool hasDns = false;
    String? legacyCipher;

    final rawLines = rawConfig.replaceAll('\r\n', '\n').split('\n');

    for (final originalLine in rawLines) {
      final trimmed = originalLine.trim();

      if (trimmed.startsWith('<') && !trimmed.startsWith('</') && trimmed.endsWith('>')) {
        insideInlineBlock = true;
        normalizedLines.add(trimmed);
        continue;
      }

      if (trimmed.startsWith('</') && trimmed.endsWith('>')) {
        insideInlineBlock = false;
        normalizedLines.add(trimmed);
        continue;
      }

      if (insideInlineBlock) {
        normalizedLines.add(originalLine);
        continue;
      }

      if (trimmed.isEmpty || trimmed.startsWith('#') || trimmed.startsWith(';')) {
        continue;
      }

      final lower = trimmed.toLowerCase();

      // Strip desktop-only or unsupported mobile directives.
      if (lower.startsWith('route-method ') ||
          lower.startsWith('script-security') ||
          lower.startsWith('register-dns') ||
          lower.startsWith('block-outside-dns') ||
          lower.startsWith('setenv opt block-outside-dns')) {
        continue;
      }

      if (lower.startsWith('data-ciphers ')) {
        hasDataCiphers = true;
      } else if (lower.startsWith('data-ciphers-fallback ')) {
        hasDataCiphersFallback = true;
      } else if (lower.startsWith('cipher ')) {
        final parts = trimmed.split(RegExp(r'\s+'));
        if (parts.length >= 2) {
          legacyCipher = parts[1].trim();
        }
      } else if (lower.startsWith('redirect-gateway')) {
        hasRedirectGateway = true;
      } else if (lower.startsWith('dhcp-option dns')) {
        hasDns = true;
      }

      normalizedLines.add(trimmed);
    }

    final extraDirectives = <String>[];

    // Ensure OpenVPN 2.7 negotiates smoothly with legacy VPNGate CBC ciphers.
    if (!hasDataCiphers) {
      final cipherList = <String>[
        'AES-256-GCM',
        'AES-128-GCM',
        'CHACHA20-POLY1305',
        'AES-128-CBC',
        'AES-256-CBC',
      ];
      if (legacyCipher != null && !cipherList.contains(legacyCipher)) {
        cipherList.add(legacyCipher);
      }
      extraDirectives.add('data-ciphers ${cipherList.join(':')}');
    }

    if (!hasDataCiphersFallback) {
      extraDirectives.add('data-ciphers-fallback ${legacyCipher ?? 'AES-128-CBC'}');
    }

    // Ensure full tunnel routing so the device public IP actually changes.
    if (!hasRedirectGateway) {
      extraDirectives.add('redirect-gateway def1 bypass-dhcp');
    }

    // Prevent DNS leaks when server does not push DNS.
    if (!hasDns) {
      extraDirectives.add('dhcp-option DNS 1.1.1.1');
      extraDirectives.add('dhcp-option DNS 8.8.8.8');
    }

    // Insert extra directives before inline cert/key blocks.
    final firstBlockIndex = normalizedLines.indexWhere(
      (line) => line.startsWith('<') && line.endsWith('>'),
    );

    if (firstBlockIndex >= 0) {
      normalizedLines.insertAll(firstBlockIndex, extraDirectives);
    } else {
      normalizedLines.addAll(extraDirectives);
    }

    return '${normalizedLines.join('\n')}\n';
  }
}
