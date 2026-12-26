# Seslendirme metinleri

Ses: Gemini 3.8 Flash TTS, **Sulafat**. Marka adı "Tariflay" diye okunur (betik kendisi çevirir, metne "Tarifly" yaz).

1. Metni `metinler.json` içinde değiştir (cümle sayısı aynı kalmalı).
2. `node ses_uret.mjs film Sulafat defter` → `sesler/defter.wav`. Ücretsiz kota günde 10 istek; her video bir istek.
3. `./yap.sh defter` → `videolar/tarifly_defter.mp4`. Ad yazılmazsa hepsi yapılır.

`sesler/kapanis.wav` beş videonun da son cümlesidir ("Tariflay. Hadi, ücretsiz indir."). Silinirse her video kendi kaydındaki kapanışı kullanır.
Gemini anahtarı Anahtar Zinciri'nde `tarifly-gemini` adıyla durur.

## Ana film → `ana`

```text
Akşam oldu... Yine aynı soru: bugün ne pişirsem?
<long pause>
Dolapta ne varsa yaz, gerisi kolay.
<long pause>
Şefin sana hemen bir tarif çıkarsın.
<long pause>
Bak, malzemesi de hazır, yapılışı da.
<long pause>
Sen pişirirken o da sana adım adım eşlik etsin.
<long pause>
Eksik mi var? Listene ekle, markette unutma.
<long pause>
Bütün tariflerin de hep elinin altında.
<long pause>
Tarifly. Hadi, ücretsiz indir.
```

## Bugün ne pişirsem → `ne_pisirsem`

```text
Dolap dolu... ama aklına hiçbir şey gelmiyor, değil mi?
<long pause>
Elinde ne varsa yaz, gerisini şefe bırak.
<long pause>
O da sana özel bir tarif hazırlasın.
<long pause>
İşte bu kadar. Malzemeler de hazır, adımlar da.
<long pause>
Tarifly. Hadi, ücretsiz indir.
```

## Yemek yapma modu → `yemek_modu`

```text
Yemek yaparken, nerede kalmıştım diye aramaktan sıkıldın mı?
<long pause>
Önce malzemelerini işaretle.
<long pause>
Sonra adım adım ilerle, hiç acele etme.
<long pause>
Zamanlayıcıyı da kur, çorban taşmasın.
<long pause>
Tarifly. Hadi, ücretsiz indir.
```

## Alışveriş listesi → `alisveris`

```text
Markettesin... ama ne alacaktın, hatırlamıyorsun.
<long pause>
Tarifteki malzemeye bir kez dokun, hemen listene eklensin.
<long pause>
Aldıkça işaretle, eve eksik dönme.
<long pause>
Tarifly. Hadi, ücretsiz indir.
```

## Tarif defteri → `defter`

```text
O güzel tarif neredeydi? Ekran görüntülerinde mi, notlarda mı?
<long pause>
Hepsini tek yerde topla, klasörlere ayır.
<long pause>
En sevdiklerin hep elinin altında olsun.
<long pause>
Arkadaşın da mı istedi? Bağlantısını gönder, yeter.
<long pause>
Tarifly. Hadi, ücretsiz indir.
```
