# Tarifly

Tariflerini klasörlerde saklayan, yemek yaparken adım adım gösteren ve elindeki malzemelerden yapay zekâyla tarif öneren kişisel tarif defteri.

**Durum:** yayında. [App Store](https://apps.apple.com/tr/app/dijital-tarif-defteri/id6759447259) · [Google Play](https://play.google.com/store/apps/details?id=com.sudekazan.tarif_defteri_yeni) · Altı dil: Türkçe, İngilizce, Almanca, İspanyolca, Fransızca, Portekizce

<p>
  <img src="ios/fastlane/screenshots/tr/2_ana_sayfa_tr.png" width="200" alt="Ana sayfa">
  <img src="ios/fastlane/screenshots/tr/1_bugun_ne_pisirsem_tr.png" width="200" alt="Bugün ne pişirsem">
  <img src="ios/fastlane/screenshots/tr/4_yemek_yapma_modu_tr.png" width="200" alt="Yemek yapma modu">
</p>

## Mimari

```mermaid
flowchart LR
  A[Flutter uygulaması] --> Y[(Cihaz)]
  A --> F[(Firebase<br>giriş, tarif, fotoğraf)]
  A -->|yapay zekâ isteği| S[Express sunucusu<br>backend/]
  S --> O[OpenRouter]
  S --> F
  S --> R[RevenueCat]
  M[AdMob] -->|izlenen reklam bildirimi| S
```

Ekranlar `lib/sayfalar/`, durum `lib/managers/`, dış servisler `lib/services/` içinde. `hosting/` paylaşılan tarif bağlantılarını, `backend/public/` tanıtım sitesini sunar.

## Üç zor karar

1. **Tarif önce cihaza yazılır.** Kaydetmek interneti beklemez; bulut kaydı arkadan gider. Buluta yazılamayan değişiklik kullanıcıya gösterilir ve yeniden denenir (`lib/services/bulut_gonderici.dart`).
2. **Yapay zekâ anahtarı ve kullanım sınırı sunucuda.** Uygulamaya konan anahtar okunabilir, sayaç değiştirilebilirdi. Karşılığında bakımı gereken küçük bir sunucu var (`backend/server.js`).
3. **Büyük ekran yeniden yazılmadı, bölündü.** 758 satırlık tarif oluşturma ekranının davranışı önce testlere yazıldı, sonra dört dosyaya ayrıldı; aynı testler değişmeden geçti (`test/tarif_olusturma_davranis_test.dart`).

## Kurulum

Flutter 3.50, Node 22 gerekir. iOS için ayrıca Xcode ve CocoaPods.

```bash
git clone https://github.com/sudekazan/tarifDefteri.git
cd tarifDefteri
flutter pub get
flutter run
```

Uygulama canlı sunucuyu kullanır. Kendi sunucunla denemek için `backend/.env` içine `OPENROUTER_API_KEY`, `REVENUECAT_SECRET_KEY` ve `FIREBASE_SERVICE_ACCOUNT_JSON` yaz, sonra:

```bash
(cd backend && npm ci && npm start)
flutter run --dart-define=API_ADRESI=http://localhost:3000/api
```

## Testler

```bash
flutter analyze --no-fatal-infos && flutter test
(cd backend && npm ci && npm test)
(cd kural_testleri && npm ci && npm test)   # Firebase CLI ve Java gerekir
```

Üçü de her PR'da GitHub Actions'ta çalışır. Sunucu, `main` dalında testler geçmeden yayınlanmaz.

## Bilinen sınırlar

- Buluta yüklenemeyen fotoğraf ve buluttan okuma hataları kullanıcıya gösterilmez.
- Bir cihazda silinen tarif, eski kopyası duran başka bir cihazdan geri gelebilir.
- Tarif kaydı ve Firebase kuralları testlidir; satın alma ve reklam akışları gerçek cihazda elle denenir.

## Yapay zekâ kullanımı

- **Uygulamada:** tarif üretme ve öneri, OpenRouter üzerinden `gpt-4o-mini` ile çalışır.
- **Geliştirmede:** kodun bir bölümü Claude Code ile yazıldı. Bu commit'lerde ortak yazar satırı bulunur.
