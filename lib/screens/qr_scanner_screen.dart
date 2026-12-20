import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/sound_manager.dart';
import '../core/utils/wifi_qr_parser.dart';
import '../game/game_session_provider.dart';
import '../networking/hotspot_manager.dart';
import '../widgets/clay_widgets.dart';

/// Camera QR scanner for connecting to the Host's Local-Only Hotspot
/// without typing the Wi-Fi passphrase manually.
class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _processing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture, AppStrings s) async {
    if (_processing) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null) continue;
      final creds = WifiQrCredentials.parse(raw);
      if (creds == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s.invalidQrMsg)),
          );
        }
        return;
      }

      setState(() => _processing = true);
      await _controller.stop();
      SoundManager.instance.playCardFlip();

      final result = await HotspotManager.instance.connectToWifi(
        ssid: creds.ssid,
        passphrase: creds.passphrase,
      );

      if (!mounted) return;
      final connected = result['connected'] == true;
      Navigator.of(context).pop(
        WifiScanOutcome(
          connected: connected,
          ssid: creds.ssid,
        ),
      );
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final s = AppStrings(prefs.language);

    return Scaffold(
      appBar: AppBar(title: Text(s.scanQrTitle)),
      body: ClayBackdrop(
        child: Stack(
          children: [
            MobileScanner(
              controller: _controller,
              onDetect: (capture) => _onDetect(capture, s),
              errorBuilder: (context, error) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ClayContainer(
                      tintColor: AppTheme.kallanCrimson,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_rounded,
                            size: 48,
                            color: AppTheme.kallanCrimson,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.cameraPermissionError,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ClayButton(
                            color: AppTheme.royalGold,
                            deepColor: AppTheme.royalGoldDeep,
                            onPressed: () {
                              HotspotManager.instance.openAppSettings();
                            },
                            child: Text(s.openAppSettingsBtn),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            // Dark cutout vignette & 3D clay corner frame
            Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: AppTheme.royalGold,
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.royalGold.withValues(alpha: 0.3),
                      blurRadius: 24,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 32,
              child: ClayContainer(
                padding: const EdgeInsets.all(16),
                child: _processing
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppTheme.emerald,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            s.connectingWifi,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.emerald,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        s.scanQrSubtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textPrimary,
                          height: 1.4,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WifiScanOutcome {
  final bool connected;
  final String ssid;

  const WifiScanOutcome({
    required this.connected,
    required this.ssid,
  });
}
