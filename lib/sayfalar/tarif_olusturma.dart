import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../managers/tarif_formu.dart';
import '../services/tarif_gorsel_kaydi.dart';
import '../tarifler_data/tarif_data.dart';
import '../utils/recipe_link_helper.dart';
import '../utils/tarif_form_bolumleri.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/kil/kil.dart';
import '../widgets/tarif_detay_parcalari.dart';
import '../widgets/tarif_olusturma_parcalari.dart';

/// Tarif ekleme ve düzenleme ekranı. Kaydedince tarifi geri döndürür; yazmak
/// onu açan sayfanın işi.
///
/// Durum `TarifFormu`'nda, bölümlerin okunup yazılması
/// tarif_form_bolumleri.dart'ta, fotoğrafların kopyalanması
/// tarif_gorsel_kaydi.dart'ta.
class TarifOlusturma extends StatefulWidget {
  const TarifOlusturma({
    super.key,
    required this.tarifData,
    this.aiResultMap,
    this.isManual = false,
  });

  final TarifData tarifData;
  final Map<String, dynamic>? aiResultMap;
  final bool isManual;

  @override
  State<TarifOlusturma> createState() => _TarifOlusturmaState();
}

class _TarifOlusturmaState extends State<TarifOlusturma> {
  late final TarifFormu _form =
      TarifFormu(widget.tarifData, aiSonucu: widget.aiResultMap);
  final ImagePicker _picker = ImagePicker();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    _form.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: _form, builder: (_, _) => _sayfa());

  Widget _sayfa() {
    return PopScope(
      canPop: !_form.doluMu,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        // Geri tuşuna basıldığında uyarı göster (yalnızca kaydedilmemiş veri varken buraya düşer)
        final confirmDiscard = await KilDiyalog.onayIste(
          context,
          ikon: Icons.warning_amber_rounded,
          tehlikeli: true,
          baslik: 'recipe_edit_discard_title'.tr(),
          mesaj: 'recipe_edit_discard_message'.tr(),
          onayEtiketi: 'recipe_edit_discard_exit'.tr(),
          vazgecEtiketi: 'recipe_edit_discard_keep'.tr(),
        );
        if (confirmDiscard == true && mounted) {
          Navigator.of(context).pop();
        }
      },
      child: KilIcSayfa(
        baslik: _form.yeniTarif
            ? 'recipe_edit_appbar_add'.tr()
            : 'recipe_edit_appbar_edit'.tr(),
        kaydirma: _scrollController,
        eylemler: [
          KilYuvarlakDugme(
            ikon: Icons.photo_camera_rounded,
            etiket: 'recipe_edit_add_photo_tooltip'.tr(),
            onPressed: _fotografSec,
          ),
        ],
        icerik: [
          // Fotoğraf ekle düğmesi ve eklenen fotoğraflar
          TarifFotoSeridi(
            yollar: _form.fotograflar,
            ekleEtiketi: 'recipe_edit_add_photo_tooltip'.tr(),
            silEtiketi: 'recipe_edit_delete_photo'.tr(),
            yuklenemediMetni: 'image_load_error'.tr(),
            bulunamadiMetni: 'image_not_found'.tr(),
            onEkle: _fotografSec,
            onSil: _form.fotografSil,
            onBuyut: _fotografiBuyut,
          ),

          // Tarif adı
          KilKart(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _form.adKutusu,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'recipe_edit_name_label'.tr(),
                hintText: 'recipe_edit_name_hint'.tr(),
                floatingLabelBehavior: FloatingLabelBehavior.always,
              ),
            ),
          ),

          TarifBolumlerBasligi(
            baslik: 'recipe_edit_sections_label'.tr(),
            ekleEtiketi: 'recipe_edit_add_section_button'.tr(),
            onEkle: _bolumMenusu,
          ),

          for (var i = 0; i < _form.bolumler.length; i++) _bolumKarti(i),

          const SizedBox(height: 8),
          KilDugme.birincil(
            etiket: 'recipe_edit_save_button'.tr(),
            ikon: Icons.check_rounded,
            tamGenislik: true,
            onPressed: _kaydet,
          ),
        ],
        altCubuk: const BannerAdWidget(),
      ),
    );
  }

  Widget _bolumKarti(int bolum) {
    final TarifBolumu veri = _form.bolumler[bolum];
    return TarifBolumDuzenleKarti(
      tur: veri['type'] ?? '',
      baslik: veri['title'] ?? '',
      maddeler: [for (final madde in veri['items']) '$madde'],
      controller: _form.maddeKutusu(bolum),
      ipucu: veri['type'] == 'yapilis'
          ? 'recipe_edit_step_placeholder'.tr()
          : 'recipe_edit_item_placeholder'.tr(),
      bolumuSilEtiketi: 'recipe_edit_delete_section'.tr(),
      maddeyiSilEtiketi: 'recipe_edit_delete_item'.tr(),
      maddeEkleEtiketi: 'recipe_edit_add_item'.tr(),
      onBolumuSil: () => _form.bolumSil(bolum),
      onMaddeDuzenle: (madde) => _maddeyiDuzenle(bolum, madde),
      onMaddeSil: (madde) => _form.maddeSil(bolum, madde),
      onMaddeEkle: (metin) => _form.maddeEkle(bolum, metin),
      onBaglantiAc: (adres) => launchRecipeUrl(context, adres),
    );
  }

  Future<void> _fotografSec() async {
    final secilen = await _picker.pickMultiImage(
      imageQuality: 70,
      maxWidth: 1600,
    );
    if (secilen.isEmpty || !mounted) return;
    _form.fotografEkle(secilen.map((f) => f.path));
  }

  void _fotografiBuyut(int sira) {
    final dosya = File(_form.fotograflar[sira]);
    if (!dosya.existsSync()) return;
    showDialog(
      context: context,
      builder: (_) => KilBuyukFoto(
        child: Image.file(dosya, fit: BoxFit.contain),
      ),
    );
  }

  void _maddeyiDuzenle(int bolum, int madde) {
    final kutu = TextEditingController(
      text: _form.bolumler[bolum]['items'][madde],
    );
    showDialog(
      context: context,
      builder: (context) => KilDiyalog(
        baslik: 'recipe_edit_edit_item'.tr(),
        icerik: TextField(controller: kutu, autofocus: true, maxLines: null),
        eylemler: [
          KilDugme.birincil(
            etiket: 'common_save'.tr(),
            tamGenislik: true,
            onPressed: () {
              _form.maddeDegistir(bolum, madde, kutu.text);
              Navigator.pop(context);
            },
          ),
          KilDiyalogMetinDugmesi(
            etiket: 'common_cancel'.tr(),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  void _bolumMenusu() {
    KilAltSayfa.goster<void>(
      context,
      baslik: 'recipe_edit_select_section_title'.tr(),
      builder: (sayfaContext) => KilSecimListesi(
        secenekler: [
          for (final tur in _form.eklenebilirTurler)
            KilSecenek(
              ikon: tarifBolumIkonu(tur),
              etiket: tarifBolumBasligi(tur),
              onTap: () {
                Navigator.pop(sayfaContext);
                _bolumEkle(tur);
              },
            ),
        ],
      ),
    );
  }

  /// Bölümü ekler ve ekranı ona (en alta) kaydırır.
  void _bolumEkle(String tur) {
    _form.bolumEkle(tur);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _kaydet() async {
    _form.bekleyenMaddeleriEkle();
    final eksik = _form.eksik;
    if (eksik != null) {
      KilBildirim.goster(context, eksik.tr(), tur: KilBildirimTuru.hata);
      return;
    }
    final resimler = await tarifGorselleriniKaydet(_form.fotograflar);
    if (mounted) Navigator.pop(context, _form.tarif(resimler: resimler));
  }
}
