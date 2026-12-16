/// Normalizes legacy OpenVPN configs (such as VPNGate profiles) for modern
/// OpenVPN 2.6/2.7 + OpenSSL 3.x engines on Windows, Android, and iOS.
class OvpnNormalizer {
  OvpnNormalizer._();

  static bool requiresUserPass(String rawConfig) {
    for (final line in rawConfig.replaceAll('\r\n', '\n').split('\n')) {
      final trimmed = line.trim().toLowerCase();
      if (trimmed.startsWith('auth-user-pass')) {
        return true;
      }
    }
    return false;
  }

  static String normalize(String rawConfig) {
    final normalizedLines = <String>[];
    bool insideInlineBlock = false;
    bool hasDataCiphers = false;
    bool hasDataCiphersFallback = false;
    bool hasRedirectGateway = false;
    bool hasDns = false;
    bool hasTlsCipher = false;
    bool hasTlsVersionMax = false;
    bool hasAuthSha1 = false;
    bool hasInlineCert = rawConfig.contains('<cert>');
    String? legacyCipher;

    final rawLines = rawConfig.replaceAll('\r\n', '\n').split('\n');

    for (final originalLine in rawLines) {
      final trimmed = originalLine.trim();

      if (trimmed.startsWith('<') &&
          !trimmed.startsWith('</') &&
          trimmed.endsWith('>')) {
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

      if (trimmed.isEmpty ||
          trimmed.startsWith('#') ||
          trimmed.startsWith(';')) {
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
      } else if (lower.startsWith('auth sha1')) {
        hasAuthSha1 = true;
      } else if (lower.startsWith('redirect-gateway')) {
        hasRedirectGateway = true;
      } else if (lower.startsWith('dhcp-option dns')) {
        hasDns = true;
      } else if (lower.startsWith('tls-cipher')) {
        hasTlsCipher = true;
      } else if (lower.startsWith('tls-version-max')) {
        hasTlsVersionMax = true;
      }

      normalizedLines.add(trimmed);
    }

    final extraDirectives = <String>[];

    // Legacy VPNGate/SoftEther nodes use SHA-1 client certificates (VPNGateClientCert).
    // OpenSSL 3.x + TLS 1.3 (RFC 8446) refuses SHA-1 client certs, causing SoftEther
    // to reply AUTH_FAILED on PUSH_REQUEST. Allowing TLS 1.2 + SECLEVEL=0 fixes this.
    if (hasAuthSha1 || hasInlineCert) {
      if (!hasTlsVersionMax) {
        extraDirectives.add('tls-version-min 1.0');
        extraDirectives.add('tls-version-max 1.2');
      }
      if (!hasTlsCipher) {
        extraDirectives.add('tls-cipher DEFAULT:@SECLEVEL=0');
      }
    }

    // Ensure OpenVPN 2.6/2.7 negotiates smoothly with legacy CBC ciphers.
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
      extraDirectives
          .add('data-ciphers-fallback ${legacyCipher ?? 'AES-128-CBC'}');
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
