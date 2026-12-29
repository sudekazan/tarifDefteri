# Tarifly linkiyle tarif paylaşma

Paylaşan (giriş yapmış) kişinin tarifi `paylasilanTarifler/{kod}` belgesine kopyalanır. Link: `https://tarifly.web.app/t/{kod}`. Tarifly yüklüyse link uygulamayı açar (`PaylasilanTarifSayfasi`, "Defterime ekle"). Yüklü değilse aynı adresteki web sayfası tarifi gösterir.

- Uygulama: `lib/services/tarif_paylasim_service.dart`, `lib/utils/tarif_paylas.dart`, `lib/sayfalar/paylasilan_tarif_sayfasi.dart`; link dinleme `lib/sayfalar/ana_kabuk.dart`.
- Web sitesi: `hosting/` (Firebase Hosting'deki `tarifly` sitesi, `firebase.json`).
- Hesap silinince kişinin paylaşım belgeleri de silinir (`deleteUserAccount`).

## Firestore kuralı

Kural `firestore.rules` içinde (`paylasilanTarifler` bölümü), testleri `kural_testleri/` klasöründe.

## Yayına almadan önce

1. Firestore kuralı canlıda olsun (2026-12-29 itibarıyla ekli).
2. Apple Developer → Identifiers → `com.sudekazan.tarifDefteri` → "Associated Domains" açık olsun (Xcode otomatik imzalama da açabilir).
3. Play uygulama imzalama SHA-256 parmak izi `hosting/.well-known/assetlinks.json` içinde (2026-11-16 eklendi).
4. Siteyi yayına al: `firebase deploy --only hosting:tarifly`
5. Kontrol: `https://tarifly.web.app/.well-known/apple-app-site-association` ve `.../assetlinks.json` açılmalı.
6. Gerçek cihazda dene: bir tarifi paylaş, linke başka telefondan dokun.

## Bilinen sınırlar

- WhatsApp önizlemesinde tarifin fotoğrafı değil genel Tarifly kartı görünür (tarife özel önizleme Cloud Functions, yani Blaze plan ister).
- Belge paylaşma anındaki kopyadır; tarif değişirse yeniden paylaşınca aynı link güncellenir.
