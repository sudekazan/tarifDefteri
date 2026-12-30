import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../tarifler_data/tarif_data.dart';
import '../utils/tarif_form_bolumleri.dart';

/// Tarif oluşturma ekranının durumu: ad, fotoğraflar, bölümler ve bölümlerin
/// "madde ekle" kutuları. Ekran bunu dinler, kendisi veri tutmaz.
class TarifFormu extends ChangeNotifier {
  TarifFormu(this._tarif, {Map<String, dynamic>? aiSonucu})
      : adKutusu = TextEditingController(text: _tarif.tarif_adi),
        fotograflar = List.of(_tarif.tarif_resimler) {
    if (aiSonucu != null) {
      bolumler = aiSonucundanBolumler(aiSonucu);
    } else if (_tarif.tarif_aciklama.isNotEmpty) {
      bolumler = kayitliBolumleriOku(_tarif);
    } else {
      bolumler = [bosTarifBolumu('malzemeler')];
    }
    _maddeKutulari = [for (final _ in bolumler) TextEditingController()];
  }

  final TarifData _tarif;
  final TextEditingController adKutusu;
  final List<String> fotograflar;
  late final List<TarifBolumu> bolumler;

  /// [bolumler] ile aynı sırada: her bölümün kendi yazı kutusu.
  late final List<TextEditingController> _maddeKutulari;

  bool get yeniTarif => _tarif.tarif_id <= 0;

  bool get doluMu =>
      adKutusu.text.isNotEmpty || bolumler.isNotEmpty || fotograflar.isNotEmpty;

  TextEditingController maddeKutusu(int bolum) => _maddeKutulari[bolum];

  void fotografEkle(Iterable<String> yollar) {
    fotograflar.addAll(yollar);
    notifyListeners();
  }

  void fotografSil(int sira) {
    fotograflar.removeAt(sira);
    notifyListeners();
  }

  /// Tarifte henüz olmayan bölüm türleri.
  List<String> get eklenebilirTurler => [
        for (final tur in tarifBolumTurleri)
          if (!bolumler.any((b) => b['type'] == tur)) tur,
      ];

  void bolumEkle(String tur) {
    bolumler.add(bosTarifBolumu(tur));
    _maddeKutulari.add(TextEditingController());
    notifyListeners();
  }

  /// Bölümü kutusuyla birlikte siler; yazılmış metin alttaki bölüme geçmez.
  void bolumSil(int bolum) {
    bolumler.removeAt(bolum);
    final silinen = _maddeKutulari.removeAt(bolum);
    notifyListeners();
    // Kutu ekrandan kalktıktan sonra bırakılır.
    WidgetsBinding.instance.addPostFrameCallback((_) => silinen.dispose());
  }

  /// Maddeyi ekler ve kutuyu temizler (klavye açık kalırsa art arda madde
  /// eklenebilir).
  void maddeEkle(int bolum, String metin) {
    if (metin.trim().isEmpty) return;
    bolumler[bolum]['items'].add(metin.trim());
    _maddeKutulari[bolum].clear();
    notifyListeners();
  }

  void maddeDegistir(int bolum, int madde, String metin) {
    if (metin.trim().isEmpty) return;
    bolumler[bolum]['items'][madde] = metin.trim();
    notifyListeners();
  }

  void maddeSil(int bolum, int madde) {
    bolumler[bolum]['items'].removeAt(madde);
    notifyListeners();
  }

  /// Kutuya yazılıp "+"ya basılmamış metinleri kendi bölümlerine madde
  /// olarak ekler; yoksa "Kaydet"e basınca o satır kaybolurdu.
  void bekleyenMaddeleriEkle() {
    for (var i = 0; i < bolumler.length; i++) {
      maddeEkle(i, _maddeKutulari[i].text);
    }
  }

  /// Kaydetmeye engel eksiğin çeviri anahtarı; eksik yoksa null.
  String? get eksik {
    if (adKutusu.text.trim().isEmpty) return 'recipe_edit_error_no_name';
    if (bolumler.isEmpty) return 'recipe_edit_error_no_section';
    if (bolumler.every((b) => b['items'].isEmpty)) {
      return 'recipe_edit_error_no_item';
    }
    return null;
  }

  /// Formdaki tarif. Kimlik, klasör ve favori işareti korunur.
  TarifData tarif({required List<String> resimler}) => TarifData(
        tarif_id: _tarif.tarif_id,
        tarif_adi: adKutusu.text.trim(),
        tarif_aciklama: bolumlerinDuzMetni(bolumler),
        tarif_aciklama_json: json.encode(bolumler),
        tarif_resimler: resimler,
        klasor_id: _tarif.klasor_id,
        isFavorite: _tarif.isFavorite,
      );

  @override
  void dispose() {
    adKutusu.dispose();
    for (final kutu in _maddeKutulari) {
      kutu.dispose();
    }
    super.dispose();
  }
}
