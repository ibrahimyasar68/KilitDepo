import 'dart:async';

import 'package:cryptography/cryptography.dart';

import '../core/crypto/crypto_service.dart';
import 'database/app_database.dart';

typedef VaultDatabaseOpener = Future<AppDatabase> Function(SecretKeyData key);

/// Açık kasa oturumu: DEK, alt anahtarlar ve şifreli veritabanı bağlantısı.
///
/// Tüm anahtarlar YALNIZCA bellekte ve yalnızca kasa açıkken bulunur.
/// [close] çağrıldığında veritabanı kapatılır ve anahtar byte'ları
/// sıfırlanır.
///
/// PLATFORM KISITI: Dart çöp toplayıcısı nesneleri taşıyıp kopya
/// bırakabileceği için sıfırlama "en iyi çaba"dır.
class VaultSession {
  VaultSession({required this._crypto, required this._openDatabase});

  final CryptoService _crypto;
  final VaultDatabaseOpener _openDatabase;

  SecretKeyData? _dek;
  VaultSubkeys? _subkeys;
  AppDatabase? _database;

  bool get isOpen => _database != null;

  SecretKeyData get dek => _require(_dek);
  SecretKeyData get fieldKey => _require(_subkeys?.fieldKey);
  AppDatabase get database => _require(_database);

  /// Açma / kapama işlemleri sırayla çalışır.
  ///
  /// GÜVENLİK: Kilitleme (kapama) sürerken biyometrik açılış hemen
  /// başlayabilir. Sıra olmadan eski kapanışın sonu yeni oturumun DEK'ini
  /// siliyor, alan anahtarı bozuk türetiliyor ve o oturumda kaydedilen
  /// şifreler sonradan çözülemiyordu. Açılış sürerken gelen kapanış da
  /// açılıştan sonra uygulanır; kilitleme isteği kaybolmaz.
  Future<void> _queue = Future<void>.value();

  Future<void> _serialized(Future<void> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.catchError((Object _) {});
    return result;
  }

  /// DEK'in sahipliğini alır, alt anahtarları türetir ve veritabanını açar.
  Future<void> open(SecretKeyData dek) => _serialized(() async {
    await _closeNow();
    _dek = dek;
    try {
      final subkeys = await _crypto.deriveSubkeys(dek);
      _subkeys = subkeys;
      _database = await _openDatabase(subkeys.databaseKey);
      // Veritabanı anahtarı artık bağlantıda; bellekteki kopyayı sil.
      subkeys.databaseKey.destroy();
    } catch (_) {
      await _closeNow();
      rethrow;
    }
  });

  Future<void> close() => _serialized(_closeNow);

  /// Yalnızca bu oturumun nesnelerini kapatır: alanlar beklemeden önce
  /// boşaltılır, böylece sonradan kurulan bir oturuma dokunulmaz.
  ///
  /// GÜVENLİK / TAKILMA: Önce asıl SQLCipher bağlantısı (executor) kapatılır
  /// ve anahtarlar silinir; beklenen yalnızca budur. Drift'in `close()`'u
  /// ayrıca açık sorgu akışlarının dinleyicilerini bekler. Riverpod 3
  /// görünmeyen ekranların akışlarını duraklattığı için (ör. Ayarlar
  /// sekmesindeyken Kasa listesi) bu bekleme hiç bitmeyebiliyor ve sıradaki
  /// açılış sonsuza dek takılıyordu. Akış temizliği bu yüzden arka planda
  /// sürer; bağlantı zaten kapalı olduğundan veriye erişim bırakmaz.
  Future<void> _closeNow() async {
    final db = _database;
    final subkeys = _subkeys;
    final dek = _dek;
    _database = null;
    _subkeys = null;
    _dek = null;
    try {
      await db?.executor.close();
    } finally {
      subkeys?.destroy();
      dek?.destroy();
    }
    if (db != null) unawaited(db.close().catchError((Object _) {}));
  }

  T _require<T>(T? value) {
    if (value == null) throw StateError('Kasa kilitli.');
    return value;
  }
}
