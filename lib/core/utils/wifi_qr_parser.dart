/// Parsed Wi-Fi credentials from a standard Android `WIFI:` QR payload.
class WifiQrCredentials {
  final String ssid;
  final String passphrase;

  const WifiQrCredentials({
    required this.ssid,
    required this.passphrase,
  });

  /// Builds a standard Android Wi-Fi QR string (`WIFI:T:WPA;S:...;P:...;;`)
  /// compatible with both stock Android Camera and in-app Join Room scanner.
  static String encode({
    required String ssid,
    required String passphrase,
  }) {
    String escape(String value) => value
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(':', r'\:')
        .replaceAll(',', r'\,');
    final type = passphrase.isEmpty ? 'nopass' : 'WPA';
    return 'WIFI:T:$type;S:${escape(ssid)};P:${escape(passphrase)};;';
  }

  static WifiQrCredentials? parse(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.toUpperCase().startsWith('WIFI:')) return null;

    final body = trimmed.substring(5);
    String? ssid;
    String password = '';

    final tokens = <String>[];
    final buf = StringBuffer();
    bool escaped = false;
    for (int i = 0; i < body.length; i++) {
      final ch = body[i];
      if (escaped) {
        buf.write(ch);
        escaped = false;
      } else if (ch == r'\') {
        escaped = true;
      } else if (ch == ';') {
        tokens.add(buf.toString());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    if (buf.isNotEmpty) {
      tokens.add(buf.toString());
    }

    for (final token in tokens) {
      if (token.startsWith('S:')) {
        ssid = token.substring(2);
      } else if (token.startsWith('P:')) {
        password = token.substring(2);
      }
    }

    if (ssid == null || ssid.isEmpty) return null;
    return WifiQrCredentials(ssid: ssid, passphrase: password);
  }
}
