import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

/// Tarif fotoğraflarının cihazdaki kalıcı klasörü. Galeriden seçilen dosya
/// geçici yerde durur; kaydederken buraya kopyalanır.
const String _klasorAdi = 'tarif_images';

/// Fotoğrafları kaydedilecek yollara çevirir. Bulut adresi olduğu gibi kalır.
/// Buluta yükleme burada beklenmez; tarifi kaydeden sayfa arkadan yükler
/// (bkz. tarifiArkadanBulutaGonder).
Future<List<String>> tarifGorselleriniKaydet(
  Iterable<String> yollar, {
  @visibleForTesting Future<Directory> Function() anaKlasor =
      getApplicationDocumentsDirectory,
}) async =>
    [
      for (final yol in yollar)
        yol.startsWith('http://') || yol.startsWith('https://')
            ? yol
            : await _kaliciKopya(yol, anaKlasor),
    ];

/// Kopyalanamayan fotoğraf için boş metin döner; ekranda kırık görsel yerine
/// bir şey gösterilmez.
Future<String> _kaliciKopya(
  String kaynak,
  Future<Directory> Function() anaKlasor,
) async {
  try {
    if (kaynak.contains(_klasorAdi) && await File(kaynak).exists()) {
      return kaynak; // Zaten kalıcı klasörde.
    }
    final klasor = Directory(path.join((await anaKlasor()).path, _klasorAdi));
    await klasor.create(recursive: true);
    final ad =
        '${DateTime.now().millisecondsSinceEpoch}_${path.basename(kaynak)}';
    final kopya = await File(kaynak).copy(path.join(klasor.path, ad));
    return kopya.path;
  } catch (e) {
    debugPrint('Görsel kopyalama hatası: $e');
    return '';
  }
}
