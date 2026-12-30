import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarif_defteri/utils/gunluk.dart';

void main() {
  final asil = debugPrint;
  tearDown(() => debugPrint = asil);

  List<String> yazilanlar(VoidCallback islem) {
    final satirlar = <String>[];
    runZoned(islem, zoneSpecification: ZoneSpecification(
      print: (_, _, _, satir) => satirlar.add(satir),
    ));
    return satirlar;
  }

  test('sürümde günlük yazılmaz, geliştirmede yazılır', () {
    debugPrint = debugPrintSynchronously;
    surumdeGunlukleriKapat(gelistirme: true);
    expect(yazilanlar(() => debugPrint('yanıt')), ['yanıt']);

    surumdeGunlukleriKapat(gelistirme: false);
    expect(yazilanlar(() => debugPrint('yanıt')), isEmpty);
  });

  // debugPrint'in kapatılması düz print'i susturmaz.
  test('uygulama kodunda düz print yok', () {
    final duzPrint = RegExp(r'(^|[^\w.])print\(');
    final bulunan = [
      for (final d in Directory('lib').listSync(recursive: true))
        if (d is File &&
            d.path.endsWith('.dart') &&
            duzPrint.hasMatch(d.readAsStringSync()))
          d.path,
    ];
    expect(bulunan, isEmpty);
  });
}
