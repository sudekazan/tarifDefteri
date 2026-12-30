import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tarif_defteri/services/tarif_gorsel_kaydi.dart';

void main() {
  late Directory gecici;
  setUp(() => gecici = Directory.systemTemp.createTempSync('gorsel_kaydi'));
  tearDown(() => gecici.deleteSync(recursive: true));

  Future<List<String>> kaydet(List<String> yollar) =>
      tarifGorselleriniKaydet(yollar, anaKlasor: () async => gecici);

  test('seçilen fotoğraf kalıcı klasöre kopyalanır', () async {
    final secilen = File('${gecici.path}/secilen.jpg')..writeAsStringSync('foto');

    final yol = (await kaydet([secilen.path])).single;

    expect(yol, startsWith('${gecici.path}/tarif_images/'));
    expect(File(yol).readAsStringSync(), 'foto');
  });

  test('bulut adresi ve kalıcı klasördeki fotoğraf olduğu gibi kalır',
      () async {
    final kalici = File('${gecici.path}/tarif_images/a.jpg')
      ..createSync(recursive: true);
    final yollar = ['https://ornek.test/a.jpg', kalici.path];

    expect(await kaydet(yollar), yollar);
  });

  test('bulunamayan fotoğraf kaydetmeyi durdurmaz', () async {
    expect(await kaydet(['${gecici.path}/yok.jpg']), ['']);
  });
}
