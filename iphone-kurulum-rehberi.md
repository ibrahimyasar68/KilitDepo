# KilitDepo'yu kendi iPhone'una kurma

Bu rehber, uygulamayı App Store olmadan, kendi Mac'inden kendi iPhone'una kurmak içindir.

## Bilmen gerekenler

- **Ücretsiz Apple hesabıyla** kurulan uygulama **7 gün** çalışır. Sonra açılmaz; Mac'ten yeniden
  kurman gerekir. Kasadaki veriler **silinmez** (uygulamayı silmediğin sürece).
- **Apple Developer Program** (yıllık ücretli) ile bu 7 gün sınırı kalkar (1 yıl geçerli olur) ve
  ileride App Store'a da yükleyebilirsin.
- Face ID ile giriş **yalnızca gerçek iPhone'da** denenebilir. Simülatör Face ID güvenliğini
  uygulamaz.

## Bir kerelik hazırlık

1. **Xcode'a Apple hesabını ekle:** Xcode → Settings (Ayarlar) → Accounts → sol alttaki **+** →
   Apple Account → kendi Apple hesabınla giriş yap.
2. **iPhone'u kabloyla Mac'e bağla.** iPhone'da "Bu bilgisayara güvenilsin mi?" sorusuna **Güven** de.
3. **Geliştirici Modu'nu aç (iPhone):** Ayarlar → Gizlilik ve Güvenlik → en altta **Geliştirici
   Modu** → aç → iPhone yeniden başlar → açılınca "Aç" de.
   (Bu seçenek, iPhone Mac'e bir kez bağlanıp Xcode tarafından görüldükten sonra çıkar.)
4. **Projeyi Xcode'da aç:** Terminal'de proje klasöründe:

   ```bash
   open ios/Runner.xcworkspace
   ```

5. Xcode'da solda **Runner** → ortada **Signing & Capabilities** sekmesi:
   - **Automatically manage signing** işaretli olsun.
   - **Team:** az önce eklediğin hesabı seç ("(Personal Team)" yazar).
   - "Bundle identifier kullanılamıyor" hatası çıkarsa: `com.iylabs.kilitdepo` sonuna kendine özel bir
     ek koy (ör. `com.iylabs.kilitdepo.ibrahim`). Bu yalnızca senin cihazındaki kurulumu etkiler.

## Kurulum (her seferinde)

1. iPhone kabloyla bağlı ve kilidi açık olsun.
2. Terminal'de proje klasöründe:

   ```bash
   flutter run --release
   ```

   Birden fazla cihaz görünürse listeden iPhone'unu seç. İlk derleme birkaç dakika sürebilir.
3. **İlk kurulumda** iPhone "Güvenilmeyen Geliştirici" diyebilir: iPhone'da Ayarlar → Genel →
   **VPN ve Aygıt Yönetimi** → kendi Apple hesabın → **Güven**. Sonra uygulamayı tekrar aç.

> `--release` önemlidir: debug sürümü iPhone'da Mac'ten ayrılınca açılmaz ve daha yavaştır.

## 7 gün dolunca

Uygulama açılmazsa iPhone'u bağla ve "Kurulum" adımlarını tekrarla. **Uygulamayı silme**: silersen
kasa da silinir. (Yine de düzenli olarak uygulama içinden **yedek** almanı öneririm.)

## Gerçek iPhone'da özellikle denenecekler

- Kurulumda biyometriyi aç → kilitle → **Face ID** ile aç (yüz tanınınca açılmalı).
- Face ID istemini **iptal et** → uyarı göstermeden ana şifre alanı kalmalı.
- Uygulamayı arka plana at → geri dön → kasa kilitli olmalı.
- Ekran görüntüsü al → siyah çıkmalı; uygulama değiştiricide içerik bulanık görünmeli.
- Bir şifre kopyala → 30 sn sonra pano temizlenmeli.
- Yedek al (Dosyalar uygulamasına kaydet) → yedeği aç; CSV içe aktarma.
