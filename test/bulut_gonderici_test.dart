import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tarif_defteri/builders/app_theme_builder.dart';
import 'package:tarif_defteri/services/bulut_gonderici.dart';
import 'package:tarif_defteri/services/firebase_service.dart';
import 'package:tarif_defteri/tarifler_data/tarif_data.dart';
import 'package:tarif_defteri/utils/tarif_kayit.dart';
import 'package:tarif_defteri/widgets/bulut_hata_uyarisi.dart';

import 'sahte_firebase.dart';

BulutKayitHatasi _hata(String kod) =>
    BulutKayitHatasi(FirebaseException(plugin: 'cloud_firestore', code: kod));

void main() {
  late BulutGonderici gonderici;
  setUpAll(AppThemeBuilder.fontlariHazirla);
  setUp(() => gonderici = BulutGonderici());

  test('internet yokluğu hata sayılmaz', () async {
    await gonderici.gonder('a', () async => throw _hata('unavailable'));
    expect(gonderici.basarisizVar, isFalse);

    await gonderici.gonder('a', () async => throw _hata('permission-denied'));
    expect(gonderici.basarisizVar, isTrue);
  });

  test('aynı kaydın eski işi yenisinin üstüne yazılmaz', () async {
    final eski = Completer<void>();
    final yazilan = <String>[];
    final eskiIs = gonderici.gonder(tarifIsi(7, 1), () => eski.future);
    await gonderici.gonder(tarifIsi(7, 1), () async => yazilan.add('yeni'));

    eski.completeError(_hata('permission-denied'));
    await eskiIs;

    expect(gonderici.basarisizVar, isFalse);
    expect(yazilan, ['yeni']);
  });

  test('klasör silinince içindeki tarifin bekleyen kaydı düşer', () async {
    await gonderici.gonder(
        tarifIsi(7, 1), () async => throw _hata('permission-denied'));
    await gonderici.gonder(
        tarifIsi(70, 1), () async => throw _hata('permission-denied'));

    var digeriDenendi = false;
    await gonderici.gonder(klasorIsi(7), () async {},
        gecersizKilinan: klasordekiTarifIsleri(7));
    expect(gonderici.basarisizVar, isTrue);

    await gonderici.gonder(tarifIsi(70, 1), () async => digeriDenendi = true);
    expect(digeriDenendi, isTrue);
    expect(gonderici.basarisizVar, isFalse);
  });

  test('çıkışta bekleyen işler sonraki hesaba kalmaz', () async {
    var deneme = 0;
    await gonderici.gonder('a', () async {
      deneme++;
      throw _hata('permission-denied');
    });
    gonderici.temizle();
    await gonderici.tekrarDene();
    expect(deneme, 1);
  });

  testWidgets(
      'sahte Firestore hata verince uyarı çıkar, tarif cihazda kalır, '
      'tekrar deneyince buluta gider', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = SahteFirestore()
      ..hata =
          FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    final servis = FirebaseService(firestore: db, auth: SahteAuth());
    final tarif = TarifData(
      tarif_id: 10,
      tarif_adi: 'Menemen',
      tarif_aciklama: '2 yumurta',
      tarif_resimler: [],
      klasor_id: 7,
    );

    await tester.pumpWidget(MaterialApp(
      theme: AppThemeBuilder.buildLightTheme(),
      home: BulutHataUyarisi(
        gonderici: gonderici,
        child: const Scaffold(body: SizedBox()),
      ),
    ));
    await yeniTarifiCihazaYaz(tarif);
    await tarifiArkadanBulutaGonder(tarif, servis.saveTarifToFirebase,
        gonderici: gonderici);
    await tester.pumpAndSettle();

    // Testte çeviri yüklenmez; anahtarın kendisi görünür.
    expect(find.text('cloud_save_error'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final kayitli = prefs.getStringList('tarifler_7')!;
    expect(json.decode(kayitli.single)['tarif_adi'], 'Menemen');
    expect(db.belgeler, isEmpty);

    db.hata = null;
    await tester.tap(find.text('cloud_save_retry'));
    await tester.pumpAndSettle();

    expect(db.belgeler['users/ayse/tarifler/7_10']?['tarif_adi'], 'Menemen');
    expect(find.text('cloud_save_error'), findsNothing);
    expect(gonderici.basarisizVar, isFalse);
  });

  testWidgets('tekrar deneme de başarısızsa uyarı yeniden çıkar',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppThemeBuilder.buildLightTheme(),
      home: BulutHataUyarisi(
        gonderici: gonderici,
        child: const Scaffold(body: SizedBox()),
      ),
    ));
    await gonderici.gonder('a', () async => throw _hata('permission-denied'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('cloud_save_retry'));
    await tester.pumpAndSettle();

    expect(find.text('cloud_save_error'), findsOneWidget);
  });
}
