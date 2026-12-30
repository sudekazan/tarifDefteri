# Reklam ödülünün sunucuda doğrulanması

Kullanıcı ödüllü reklam izleyince "+1 hak" alır. Bu hakkın gerçekten izlenmiş bir reklam için verildiğini sunucu AdMob'dan öğrenir (sunucu tarafı doğrulama, SSV).

1. Uygulama her reklam için tek kullanımlık bir ödül kodu üretir ve reklama ekler.
2. Reklam izlenince AdMob, `GET /api/admob-odul` adresine kodu imzalı olarak gönderir. Sunucu imzayı Google'ın açık anahtarıyla doğrular ve `adRewards/{kod}` belgesine yazar.
3. Uygulama aynı kodla `POST /api/grant-bonus-ai-use` ister. Bir kod en fazla bir hak verir.

Kod: `backend/odul.js`, `backend/server.js`, `lib/services/ad_service.dart`. Testler: `backend/test/odul.test.js`.

## Geçiş

`ODUL_DOGRULAMA_ZORUNLU` ortam değişkeni `true` değilken doğrulanmamış istek de hak alır; kod göndermeyen eski sürümler çalışmaya devam eder. Aynı kod bu dönemde de ikinci kez kullanılamaz.

Zorunlu hale getirmek için sırayla:

1. AdMob panelinde iki ödüllü reklam biriminin (Android ve iOS) sunucu tarafı doğrulama adresine `https://api.dijitaltarifdefteri.com.tr/api/admob-odul` yaz ve paneldeki deneme düğmesiyle dene.
2. Ödül kodu gönderen sürümü mağazalarda yayınla.
3. Firestore'da yeni `adRewards` belgelerinde `dogrulandi: true` göründüğünü kontrol et.
4. Kullanıcıların çoğu yeni sürüme geçince GitHub Secrets'taki `TARIF_API_ENV` içine `ODUL_DOGRULAMA_ZORUNLU=true` ekle.

## Zorunluyken değişen

2026-11-11 kararına göre reklam yüklenemezse hak yine verilir. Zorunlu hale gelince bu durumda hak verilemez, çünkü izlenmiş reklam yoktur. 4. adımdan önce bu kararın değişip değişmeyeceği netleşmeli.
