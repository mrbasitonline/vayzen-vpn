import 'package:flutter_test/flutter_test.dart';
import 'package:vayzen_vpn/services/ovpn_normalizer.dart';

void main() {
  test('OvpnNormalizer injects OpenSSL 3 TLS 1.2/SECLEVEL=0, ciphers, gateway redirect, and DNS', () {
    const sample = '''
# VPNGate sample config
client
dev tun
proto tcp
remote 1.2.3.4 443
cipher AES-128-CBC
auth SHA1
route-method exe
<ca>
-----BEGIN CERTIFICATE-----
TESTCERT
-----END CERTIFICATE-----
</ca>
''';

    final result = OvpnNormalizer.normalize(sample);

    expect(result, contains('tls-version-max 1.2'));
    expect(result, contains('tls-cipher DEFAULT:@SECLEVEL=0'));
    expect(result, contains('data-ciphers '));
    expect(result, contains('data-ciphers-fallback AES-128-CBC'));
    expect(result, contains('redirect-gateway def1 bypass-dhcp'));
    expect(result, contains('dhcp-option DNS 1.1.1.1'));
    expect(result, isNot(contains('route-method exe')));
    expect(result, contains('TESTCERT'));
    expect(OvpnNormalizer.requiresUserPass(sample), isFalse);
  });
}
