import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';

import '../tarifler_data/tarif_data.dart';

/// Tarif oluşturma ekranının bölümleri: kayıtlı tariften ya da yapay zekâ
/// sonucundan okunur, kaydederken düz metne çevrilir.
///
/// Her bölüm `{'title', 'type', 'items'}` alanlı bir Map'tir (tarif
/// detayındaki okuma için bkz. tarif_bolumleri.dart).
typedef TarifBolumu = Map<String, dynamic>;

/// Bölüm türleri ve başlıklarının çeviri anahtarları, menüdeki sırayla.
const Map<String, String> _baslikAnahtarlari = {
  'malzemeler': 'recipe_section_ingredients',
  'harc': 'recipe_section_filling',
  'yapilis': 'recipe_section_instructions',
  'hamur': 'recipe_section_dough',
  'serbet': 'recipe_section_syrup',
  'sos': 'recipe_section_sauce',
  'puf_noktasi': 'recipe_section_tips',
  'linkler': 'recipe_section_links',
};

Iterable<String> get tarifBolumTurleri => _baslikAnahtarlari.keys;

String tarifBolumBasligi(String tur) => _baslikAnahtarlari[tur]?.tr() ?? '';

TarifBolumu bosTarifBolumu(String tur) =>
    {'title': tarifBolumBasligi(tur), 'type': tur, 'items': <String>[]};

/// Eski düz metin tariflerde her dilde bölüm başlığı sayılan satırlar.
const Map<String, List<String>> _metinBasliklari = {
  'malzemeler': [
    'malzemeler', 'ingredients', 'zutaten', 'ingredientes', 'ingrédients', //
  ],
  'harc': ['harç', 'filling', 'füllung', 'relleno', 'garniture', 'recheio'],
  'hamur': ['hamuru', 'dough', 'teig', 'masa', 'pâte'],
  'serbet': ['şerbeti', 'syrup', 'sirup', 'almíbar', 'sirop', 'calda'],
  'yapilis': ['yapılışı', 'instructions', 'anleitung', 'instrucciones'],
  'linkler': ['linkler', 'links', 'enlaces', 'liens'],
  'sos': ['sosu', 'sos', 'sauce', 'soße', 'salsa', 'molho'],
  'puf_noktasi': [
    'püf noktası', 'püf noktalari', 'püf noktaları', //
    'tips', 'tipps', 'consejos', 'astuces', 'dicas',
  ],
};

/// Kayıtlı tarifin bölümleri. Yeni tariflerde JSON'dan, eskilerde düz
/// metinden okunur.
List<TarifBolumu> kayitliBolumleriOku(TarifData tarif) {
  final jsonMetni = tarif.tarif_aciklama_json;
  if (jsonMetni != null && jsonMetni.isNotEmpty) {
    try {
      return [
        for (final e in json.decode(jsonMetni) as List)
          {
            'title': e['title'],
            'type': e['type'],
            'items': List<String>.from(e['items'] ?? []),
            'isExpanded': e['isExpanded'] ?? true,
          },
      ];
    } catch (e) {
      debugPrint('Tarif bölümleri JSON çözülemedi: $e');
    }
  }
  return _duzMetniOku(tarif.tarif_aciklama);
}

List<TarifBolumu> _duzMetniOku(String metin) {
  final bolumler = <TarifBolumu>[];
  var baslik = '';
  var tur = '';
  var maddeler = <String>[];

  void bolumuKapat() {
    if (baslik.isEmpty || maddeler.isEmpty) return;
    bolumler.add({'title': baslik, 'type': tur, 'items': maddeler});
  }

  for (final satir in metin.split('\n').map((s) => s.trim())) {
    final yeniTur = _metinBasliklari.entries
        .where((e) => e.value.contains(satir.toLowerCase()))
        .firstOrNull
        ?.key;
    if (yeniTur != null) {
      bolumuKapat();
      baslik = satir;
      tur = yeniTur;
      maddeler = [];
      continue;
    }
    final madde = _maddeMetni(satir);
    if (madde != null && madde.isNotEmpty) maddeler.add(madde);
  }
  bolumuKapat();
  return bolumler;
}

/// Satır bir maddeyse işaretsiz metni, değilse null.
String? _maddeMetni(String satir) {
  for (final isaret in const ['*', '•', '🔗']) {
    if (satir.startsWith(isaret)) return satir.substring(isaret.length).trim();
  }
  final numara = RegExp(r'^\d+\.\s*').firstMatch(satir);
  return numara == null ? null : satir.substring(numara.end).trim();
}

/// Yapay zekâ sonucunu bölümlere çevirir.
List<TarifBolumu> aiSonucundanBolumler(Map<String, dynamic> sonuc) {
  TarifBolumu bolum(String? baslik, String tur, List maddeler) => {
        'title': baslik ?? tarifBolumBasligi(tur),
        'type': tur,
        'items': [for (final m in maddeler) '$m'],
        'isExpanded': true,
      };

  final gruplar = sonuc['icindekiler'];
  final adimlar = sonuc['adimlar'];
  final puf = sonuc['puf_noktasi'];
  return [
    if (gruplar is List)
      for (final grup in gruplar.whereType<Map>())
        if (grup['malzemeler'] != null)
          bolum(
            grup['bolum_adi'],
            _aiGrubununTuru(grup['bolum_adi']),
            grup['malzemeler'],
          ),
    if (adimlar is List) bolum(null, 'yapilis', adimlar),
    if (puf != null && '$puf'.isNotEmpty) bolum(null, 'puf_noktasi', [puf]),
  ];
}

String _aiGrubununTuru(String? baslik) {
  final ad = baslik?.toLowerCase() ?? '';
  if (ad.contains('sos')) return 'sos';
  if (ad.contains('hamur')) return 'hamur';
  if (ad.contains('iç') || ad.contains('harç')) return 'harc';
  if (ad.contains('şerbet') || ad.contains('serbet')) return 'serbet';
  if (ad.contains('püf') || ad.contains('ipucu')) return 'puf_noktasi';
  return 'malzemeler';
}

/// Bölümlerin `tarif_aciklama` alanına yazılan düz metni.
String bolumlerinDuzMetni(List<TarifBolumu> bolumler) {
  final metin = StringBuffer();
  for (final bolum in bolumler) {
    metin.write('\n${bolum['title']}\n');
    for (final (i, madde) in (bolum['items'] as List).indexed) {
      final isaret = switch (bolum['type']) {
        'yapilis' => '${i + 1}.',
        'linkler' => '🔗',
        _ => '*',
      };
      metin.write('$isaret $madde\n');
    }
  }
  return metin.toString().trim();
}
