import 'package:flutter_test/flutter_test.dart';
import 'package:kallanum_policum/core/utils/wifi_qr_parser.dart';

void main() {
  group('WifiQrCredentials', () {
    test('encodes and parses Local-Only Hotspot SSID and passphrase', () {
      const ssid = 'AndroidShare_4821';
      const pass = 'kp_pass;123:test';

      final encoded = WifiQrCredentials.encode(ssid: ssid, passphrase: pass);
      expect(encoded.startsWith('WIFI:T:WPA;'), isTrue);

      final parsed = WifiQrCredentials.parse(encoded);
      expect(parsed, isNotNull);
      expect(parsed!.ssid, ssid);
      expect(parsed.passphrase, pass);
    });

    test('returns null for non-wifi QR strings', () {
      expect(WifiQrCredentials.parse('https://example.com'), isNull);
      expect(WifiQrCredentials.parse('WIFI:T:WPA;S:;P:123;;'), isNull);
    });
  });
}
