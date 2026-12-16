import 'package:flutter_test/flutter_test.dart';
import 'package:kallanum_policum/core/utils/app_updater.dart';

void main() {
  group('AppUpdater version comparison', () {
    test('detects newer semver or build number', () {
      expect(AppUpdater.isRemoteNewerForTest('v1.0.1', '1.0.0', 1), isTrue);
      expect(AppUpdater.isRemoteNewerForTest('v1.0.0+2', '1.0.0', 1), isTrue);
      expect(AppUpdater.isRemoteNewerForTest('v2.0.0+1', '1.9.9', 99), isTrue);
    });

    test('returns false when remote version is equal or older', () {
      expect(AppUpdater.isRemoteNewerForTest('v1.0.0+1', '1.0.0', 1), isFalse);
      expect(AppUpdater.isRemoteNewerForTest('v1.0.0', '1.0.0', 1), isFalse);
      expect(AppUpdater.isRemoteNewerForTest('v0.9.9', '1.0.0', 1), isFalse);
    });
  });
}
