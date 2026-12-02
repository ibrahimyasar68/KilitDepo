import 'package:flutter_test/flutter_test.dart';
import 'package:kilitdepo/core/security/screen_security.dart';

void main() {
  group('Ekran koruması geliştirme istisnası', () {
    test('yalnızca debug derlemesinde VE açık istekle kapatılabilir', () {
      expect(
        ScreenSecurity.allowScreenshots(isDebugBuild: true, requested: true),
        isTrue,
      );
      // Yayın / profil derlemesinde istek yok sayılır.
      expect(
        ScreenSecurity.allowScreenshots(isDebugBuild: false, requested: true),
        isFalse,
      );
      expect(
        ScreenSecurity.allowScreenshots(isDebugBuild: true, requested: false),
        isFalse,
      );
      expect(
        ScreenSecurity.allowScreenshots(isDebugBuild: false, requested: false),
        isFalse,
      );
    });

    test('bayrak verilmeden koruma açık kalır', () {
      // Testler KD_ALLOW_SCREENSHOTS tanımlanmadan çalışır.
      expect(ScreenSecurity.screenshotsAllowed, isFalse);
    });
  });
}
