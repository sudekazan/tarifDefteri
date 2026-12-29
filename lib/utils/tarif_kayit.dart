import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/bulut_gonderici.dart';
import '../services/revenuecat_service.dart';
import '../tarifler_data/tarif_data.dart';

/// Tariflerin cihazdaki (SharedPreferences) kaydı.
///
/// Kural: tarif önce cihaza yazılır ve ekran güncellenir; buluta gönderme
/// beklenmez. Firestore yazması internet yokken sunucu onaylayana kadar
/// bitmez; beklenirse tarif kaydedilmemiş gibi görünür.

String _anahtar(int klasorId) => 'tarifler_$klasorId';

/// Yeni tarifi kendi klasörünün listesine ekler.
Future<void> yeniTarifiCihazaYaz(TarifData tarif) async {
  final prefs = await SharedPreferences.getInstance();
  final key = _anahtar(tarif.klasor_id);
  final liste = prefs.getStringList(key) ?? [];
  liste.add(json.encode(tarif.toMap()));
  await prefs.setStringList(key, liste);
}

/// Düzenlenmiş tarifi cihazdaki kaydının yerine yazar. Kayıt bulunamazsa
/// (tarif silinmişse) hiçbir şey yazmaz ve false döner.
Future<bool> tarifiCihazdaGuncelle(TarifData tarif) async {
  final prefs = await SharedPreferences.getInstance();
  final key = _anahtar(tarif.klasor_id);
  final liste = prefs.getStringList(key) ?? [];
  final idx = liste.indexWhere(
    (e) => json.decode(e)['tarif_id'] == tarif.tarif_id,
  );
  if (idx == -1) return false;
  liste[idx] = json.encode(tarif.toMap());
  await prefs.setStringList(key, liste);
  return true;
}

/// Tarifi cihazdan siler.
Future<void> tarifiCihazdanSil(int klasorId, int tarifId) async {
  final prefs = await SharedPreferences.getInstance();
  final key = _anahtar(klasorId);
  final liste = prefs.getStringList(key) ?? [];
  liste.removeWhere((e) => json.decode(e)['tarif_id'] == tarifId);
  await prefs.setStringList(key, liste);
}

/// Cihaza yazılmış tarifi beklemeden buluta gönderir. [gonder] bulut
/// kaydını yapar ve fotoğrafların son yollarını (yüklenenler için bulut
/// adresi) döndürür; yollar değiştiyse cihazdaki kayıt da güncellenir.
///
/// Kullanıcı bu arada fotoğrafları yeniden düzenlediyse cihazdaki kayda
/// dokunulmaz. Bulut reddederse tarif cihazda kalır, [BulutGonderici]
/// kullanıcıyı uyarır.
Future<void> tarifiArkadanBulutaGonder(
  TarifData tarif,
  Future<List<String>> Function(TarifData tarif) gonder, {
  BulutGonderici? gonderici,
}) {
  return (gonderici ?? BulutGonderici.ornek).gonder(
      tarifIsi(tarif.klasor_id, tarif.tarif_id), () async {
    final onceki = List<String>.from(tarif.tarif_resimler);
    final bulut = await gonder(tarif);
    if (listEquals(onceki, bulut)) return;

    final prefs = await SharedPreferences.getInstance();
    final key = _anahtar(tarif.klasor_id);
    final liste = prefs.getStringList(key) ?? [];
    final idx = liste.indexWhere(
      (e) => json.decode(e)['tarif_id'] == tarif.tarif_id,
    );
    if (idx == -1) return;
    final map = json.decode(liste[idx]) as Map<String, dynamic>;
    final kayitli = List<String>.from(map['tarif_resimler'] ?? const []);
    if (!listEquals(kayitli, onceki)) return;
    map['tarif_resimler'] = bulut;
    liste[idx] = json.encode(map);
    await prefs.setStringList(key, liste);
  });
}

/// Tarifi başka klasöre taşır: önce cihazda taşır, sonra buluta yazar.
/// Bulut beklenmez; internet yokken yazma bitmez, beklenirse tarif cihazdaki
/// iki klasörde de olmazdı.
Future<void> tarifiTasi(
  TarifData tarif,
  int yeniKlasorId, {
  required Future<List<String>> Function(TarifData tarif) kaydet,
  required Future<void> Function(int klasorId, int tarifId) sil,
  BulutGonderici? gonderici,
}) async {
  final eskiKlasorId = tarif.klasor_id;
  if (eskiKlasorId == yeniKlasorId) return;
  tarif.klasor_id = yeniKlasorId;
  tarif.updatedAt = DateTime.now().millisecondsSinceEpoch;
  await yeniTarifiCihazaYaz(tarif);
  await tarifiCihazdanSil(eskiKlasorId, tarif.tarif_id);

  unawaited(tarifiArkadanBulutaGonder(tarif, kaydet, gonderici: gonderici));
  unawaited((gonderici ?? BulutGonderici.ornek).gonder(
    tarifIsi(eskiKlasorId, tarif.tarif_id),
    () => sil(eskiKlasorId, tarif.tarif_id),
  ));
}

/// Ücretsiz kullanıcıda klasör dolu mu (klasör başına tarif sınırı)?
/// Tarif hangi yoldan gelirse gelsin (elle, yapay zekâ, Ne pişirsem,
/// klasöre taşıma) eklemeden önce buna bakılır. Premium'da hep false.
Future<bool> klasorTarifSiniriDolduMu(int klasorId, {bool? premium}) async {
  if (premium ?? RevenueCatService.isProUser) return false;
  final prefs = await SharedPreferences.getInstance();
  final sayi = (prefs.getStringList(_anahtar(klasorId)) ?? []).length;
  return sayi >= RevenueCatService.freeTarifPerKlasorLimit;
}
