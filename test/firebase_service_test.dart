import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarif_defteri/services/bulut_gonderici.dart';
import 'package:tarif_defteri/services/firebase_service.dart';
import 'package:tarif_defteri/tarifler_data/klasor_data.dart';
import 'package:tarif_defteri/tarifler_data/tarif_data.dart';

import 'sahte_firebase.dart';

TarifData _tarif() => TarifData(
      tarif_id: 10,
      tarif_adi: 'Menemen',
      tarif_aciklama: '2 yumurta',
      tarif_resimler: [],
      klasor_id: 7,
    );

void main() {
  late SahteFirestore db;
  late FirebaseService servis;

  setUp(() {
    db = SahteFirestore();
    servis = FirebaseService(firestore: db, auth: SahteAuth());
  });

  group('bulut reddedince hata yukarı taşınır', () {
    final reddedildi =
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    final beklenen = throwsA(
      isA<BulutKayitHatasi>().having((e) => e.cevrimdisi, 'cevrimdisi', false),
    );

    setUp(() => db.hata = reddedildi);

    test('klasör kaydı', () {
      final klasor = KlasorData(klasor_id: 7, klasor_adi: 'Çorbalar');
      expect(servis.saveKlasorToFirebase(klasor), beklenen);
    });
    test('klasör silme', () {
      expect(servis.deleteKlasorFromFirebase(7), beklenen);
    });
    test('tarif kaydı', () {
      expect(servis.saveTarifToFirebase(_tarif()), beklenen);
    });
    test('tarif güncelleme', () {
      expect(servis.updateTarifInFirebase(_tarif()), beklenen);
    });
    test('tarif silme', () {
      expect(servis.deleteTarifFromFirebase(7, 10), beklenen);
    });
  });

  group('klasör silme', () {
    const klasorYolu = 'users/ayse/klasorler/7';

    void klasoruDoldur(int tarifSayisi) {
      db.belgeler[klasorYolu] = {'klasor_id': 7};
      for (var i = 0; i < tarifSayisi; i++) {
        db.belgeler['users/ayse/tarifler/7_$i'] = {'klasor_id': 7};
      }
      db.belgeler['users/ayse/klasorler/8'] = {'klasor_id': 8};
      db.belgeler['users/ayse/tarifler/8_1'] = {'klasor_id': 8};
    }

    test('klasör ve içindeki tarifler silinir, diğer klasör kalır', () async {
      klasoruDoldur(20);
      await servis.deleteKlasorFromFirebase(7);
      expect(db.belgeler.keys,
          ['users/ayse/klasorler/8', 'users/ayse/tarifler/8_1']);
    });

    test('küçük klasör tek seferde silinir, yarım kalamaz', () async {
      klasoruDoldur(20);
      db.kalanYazma = 1;
      await servis.deleteKlasorFromFirebase(7);
      expect(db.belgeler.length, 2);
    });

    test('ortada kesilen silmede klasör kalır, tekrar denenince tamamlanır',
        () async {
      klasoruDoldur(1200);
      db.kalanYazma = 1;
      await expectLater(
        servis.deleteKlasorFromFirebase(7),
        throwsA(isA<BulutKayitHatasi>()),
      );
      expect(db.belgeler, contains(klasorYolu));
      expect(db.belgeler.length, lessThan(1203));

      db.kalanYazma = null;
      await servis.deleteKlasorFromFirebase(7);
      expect(db.belgeler.length, 2);
    });
  });

  test('bulutta olmayan tarif güncellenince baştan kaydedilir', () async {
    await servis.updateTarifInFirebase(_tarif());

    expect(db.belgeler['users/ayse/tarifler/7_10']?['tarif_id'], 10);
  });
}
