import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:screen_protector/screen_protector.dart';

/// Ekran görüntüsü / kayıt engeli ve uygulama değiştirici gizlemesi.
///
/// - Android: FLAG_SECURE yerel olarak MainActivity.onCreate içinde, Flutter
///   ilk kareyi çizmeden önce ayarlanır (ekran görüntüsü, kayıt ve "son
///   uygulamalar" önizlemesi engellenir). Burada ek bir şey gerekmez.
/// - iOS:
///   * Uygulama değiştiricide içerik bulanıklaştırılır (resmi yöntem).
///   * Ekran görüntüsü/kaydı siyah çıkar. PLATFORM KISITI: Apple bunun için
///     resmi bir API sunmaz; screen_protector "güvenli metin alanı"
///     yöntemini kullanır. Gelecekteki bir iOS sürümünde çalışmayı
///     bırakabilir; bu durumda uygulama çalışmaya devam eder, yalnızca
///     görüntüler siyah çıkmaz.
///
/// GELİŞTİRME İSTİSNASI (kullanıcı kararı, 2 Aralık 2026): simülatörde / test
/// cihazında görsel test ve mağaza görüntüleri için koruma kapatılabilir:
///
///     flutter run --debug --dart-define=KD_ALLOW_SCREENSHOTS=true
///
/// GÜVENLİK: Bu yalnızca DEBUG derlemesinde işe yarar. `kDebugMode` yayın ve
/// profil derlemelerinde derleme zamanında `false`'tur; bu yol koddan
/// tamamen çıkarılır ve koruma her zaman açık kalır. Android tarafı ayrıca
/// yalnızca "debuggable" uygulamada FLAG_SECURE'u kaldırır (çift kilit).
abstract final class ScreenSecurity {
  static const bool _requested = bool.fromEnvironment('KD_ALLOW_SCREENSHOTS');

  static const MethodChannel _android = MethodChannel(
    'com.iylabs.kilitdepo/screen',
  );

  /// Korumanın kapatılmasına izin var mı? Yalnızca debug + açık istek.
  @visibleForTesting
  static bool allowScreenshots({
    required bool isDebugBuild,
    required bool requested,
  }) => isDebugBuild && requested;

  static bool get screenshotsAllowed =>
      allowScreenshots(isDebugBuild: kDebugMode, requested: _requested);

  static Future<void> enable() async {
    if (screenshotsAllowed) {
      debugPrint(
        'KilitDepo: EKRAN KORUMASI KAPALI (yalnızca debug, '
        'KD_ALLOW_SCREENSHOTS=true).',
      );
      if (Platform.isAndroid) {
        try {
          await _android.invokeMethod<void>('allowScreenshotsInDebug');
        } on Object {
          // Kaldırılamazsa koruma açık kalır (güvenli taraf).
        }
      }
      return;
    }
    if (!Platform.isIOS) return;
    try {
      await ScreenProtector.protectDataLeakageWithBlur();
      await ScreenProtector.preventScreenshotOn();
    } on Object {
      // Koruma etkinleştirilemezse uygulama yine açılır.
    }
  }
}
