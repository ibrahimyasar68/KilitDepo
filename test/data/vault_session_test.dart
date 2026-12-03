import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kilitdepo/core/crypto/crypto_service.dart';
import 'package:kilitdepo/data/database/app_database.dart';
import 'package:kilitdepo/data/vault_session.dart';

void main() {
  final crypto = CryptoService();

  test(
    'açılınca anahtarlar ve veritabanı hazır, kapanınca temizlenir',
    () async {
      late AppDatabase db;
      List<int>? receivedKey;
      final session = VaultSession(
        crypto: crypto,
        openDatabase: (key) async {
          receivedKey = List.of(key.bytes);
          return db = AppDatabase(NativeDatabase.memory());
        },
      );
      final dek = crypto.generateDek();
      final subkeys = await crypto.deriveSubkeys(dek);

      await session.open(dek);
      expect(session.isOpen, isTrue);
      // Veritabanına DEK'in kendisi değil, HKDF alt anahtarı verilir.
      expect(receivedKey, subkeys.databaseKey.bytes);
      expect(receivedKey, isNot(dek.bytes));
      expect(session.fieldKey.bytes, subkeys.fieldKey.bytes);
      await db.customSelect('SELECT 1').get();

      await session.close();
      expect(session.isOpen, isFalse);
      expect(dek.isDestroyed, isTrue);
      expect(() => session.dek, throwsStateError);
      expect(() => session.fieldKey, throwsStateError);
      expect(() => session.database, throwsStateError);
    },
  );

  test(
    'kapanış sürerken yeniden açılan oturumun anahtarları bozulmaz',
    () async {
      // Gerçek hata (iOS simülatörü): kilitle → anında biyometrik açılış.
      // Eski kapanış veritabanını kapatmayı beklerken yeni oturum açılıyor,
      // kapanışın geri kalanı YENİ oturumun DEK'ini siliyordu; alan
      // anahtarı sıfırlardan türetiliyor ve o oturumda kaydedilen şifreler
      // sonradan çözülemiyordu.
      final session = VaultSession(
        crypto: crypto,
        openDatabase: (_) async => _SlowCloseDatabase(),
      );
      await session.open(crypto.generateDek());

      final dek = crypto.generateDek();
      final expected = await crypto.deriveSubkeys(dek.copy());

      final closing = session.close(); // bilerek beklenmiyor
      await session.open(dek);
      await closing;

      expect(session.isOpen, isTrue);
      expect(dek.isDestroyed, isFalse);
      expect(session.fieldKey.bytes, expected.fieldKey.bytes);
      await session.close();
    },
  );

  test('açılış sürerken istenen kapanış açılıştan sonra uygulanır', () async {
    final session = VaultSession(
      crypto: crypto,
      openDatabase: (_) async => _SlowCloseDatabase(),
    );
    final opening = session.open(crypto.generateDek());
    await session.close();
    await opening;
    // Kilitleme isteği kaybolmaz: oturum açık kalmaz.
    expect(session.isOpen, isFalse);
  });

  test(
    'duraklatılmış bir akış kapanışı ve sonraki açılışı kilitlemez',
    () async {
      // Gerçek hata (iOS simülatörü): Ayarlar sekmesindeyken Kasa listesi
      // görünmediği için Riverpod 3 listenin veritabanı akışını duraklatır.
      // Drift'in close()'u akış dinleyicilerinin kapanmasını beklediğinden
      // kilitleme hiç bitmiyor, sıradaki açılış sonsuza dek dönüyordu.
      late AppDatabase db;
      final session = VaultSession(
        crypto: crypto,
        openDatabase: (_) async => db = AppDatabase(NativeDatabase.memory()),
      );
      await session.open(crypto.generateDek());
      final subscription = db.customSelect('SELECT 1').watch().listen((_) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));
      subscription.pause();

      await session.close().timeout(const Duration(seconds: 2));
      expect(session.isOpen, isFalse);
      await session
          .open(crypto.generateDek())
          .timeout(const Duration(seconds: 2));
      expect(session.isOpen, isTrue);
      await session.close();
    },
  );

  test('veritabanı açılamazsa DEK sıfırlanır ve hata yükselir', () async {
    final session = VaultSession(
      crypto: crypto,
      openDatabase: (_) async => throw StateError('açılamadı'),
    );
    final dek = crypto.generateDek();
    await expectLater(session.open(dek), throwsStateError);
    expect(session.isOpen, isFalse);
    expect(dek.isDestroyed, isTrue);
  });
}

/// Kapanışı zaman alan veritabanı (gerçek SQLCipher kapanışını taklit eder).
class _SlowCloseDatabase extends AppDatabase {
  _SlowCloseDatabase() : super(NativeDatabase.memory());

  @override
  Future<void> close() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await super.close();
  }
}
