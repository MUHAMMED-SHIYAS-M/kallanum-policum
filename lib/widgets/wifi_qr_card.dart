import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/wifi_qr_parser.dart';
import 'clay_widgets.dart';

/// Displays a crisp, high-contrast scannable Wi-Fi QR code for a Host's
/// Local-Only Hotspot so other phones connect without typing the password.
class WifiQrCard extends StatelessWidget {
  final String ssid;
  final String passphrase;
  final AppStrings strings;
  final double qrSize;

  const WifiQrCard({
    super.key,
    required this.ssid,
    required this.passphrase,
    required this.strings,
    this.qrSize = 185,
  });

  @override
  Widget build(BuildContext context) {
    final qrData = WifiQrCredentials.encode(
      ssid: ssid,
      passphrase: passphrase,
    );

    return ClayWell(
      accentColor: AppTheme.emerald,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                color: AppTheme.emerald,
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  strings.wifiQrTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppTheme.emerald,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.emerald.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: QrImageView(
              data: qrData,
              version: QrVersions.auto,
              size: qrSize,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Color(0xFF0E1324),
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Color(0xFF0E1324),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            strings.wifiQrHint,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
