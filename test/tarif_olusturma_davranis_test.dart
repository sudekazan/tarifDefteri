import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarif_defteri/sayfalar/tarif_olusturma.dart';
import 'package:tarif_defteri/tarifler_data/tarif_data.dart';
import 'package:tarif_defteri/widgets/kil/kil.dart';

/// Tarif oluşturma ekranının davranışı, ekrandan bakarak. Ekranın içi
/// yeniden düzenlenirse bu testler değişmeden geçmeli.
void main() {
  Object? sonuc;
  setUp(() => sonuc = null);

  TarifData tarif({
    int id = 5,
    String ad = 'Menemen',
    String aciklama = '',
    String? bolumlerJson,
    List<String> resimler = const [],
    bool favori = false,
  }) =>
      TarifData(
        tarif_id: id,
        tarif_adi: ad,
        tarif_aciklama: aciklama,
        tarif_aciklama_json: bolumlerJson,
        tarif_resimler: List.of(resimler),
        klasor_id: 3,
        isFavorite: favori,
      );

  // Buluttaki fotoğraf testte yüklenemez ve bekleme halkası hep döner;
  // bu yüzden pumpAndSettle kullanılmaz.
  Future<void> bekle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> ac(WidgetTester tester, TarifOlusturma sayfa) async {
    tester.view.physicalSize = const Size(400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [KilRenkleri.acik]),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => sonuc = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => sayfa),
            ),
            child: const Text('aç'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('aç'));
    await bekle(tester);
  }

  Future<TarifData> kaydet(WidgetTester tester) async {
    await tester.tap(find.text('recipe_edit_save_button'));
    await bekle(tester);
    return sonuc as TarifData;
  }

  List<(String, String, List<String>)> bolumler(TarifData t) => [
        for (final b in json.decode(t.tarif_aciklama_json!) as List)
          (b['title'], b['type'], List<String>.from(b['items'])),
      ];

  testWidgets('eski düz metin bölümlere ayrılır ve aynı biçimde kaydedilir',
      (tester) async {
    await ac(
      tester,
      TarifOlusturma(
        tarifData: tarif(
          aciklama: 'Malzemeler\n* 2 yumurta\n• 1 domates\n\n'
              'İşaretsiz satır\n'
              'Sosu\n* yoğurt\n'
              'Yapılışı\n1. Doğra\n2. Pişir\n'
              'Linkler\n🔗 https://ornek.test\n'
              'Püf noktası\n* Kısık ateş',
        ),
      ),
    );
    final t = await kaydet(tester);

    expect(bolumler(t).map((b) => '${b.$1}|${b.$2}|${b.$3.join(',')}'), [
      'Malzemeler|malzemeler|2 yumurta,1 domates',
      'Sosu|sos|yoğurt',
      'Yapılışı|yapilis|Doğra,Pişir',
      'Linkler|linkler|https://ornek.test',
      'Püf noktası|puf_noktasi|Kısık ateş',
    ]);
    expect(
      t.tarif_aciklama,
      'Malzemeler\n* 2 yumurta\n* 1 domates\n\n'
      'Sosu\n* yoğurt\n\n'
      'Yapılışı\n1. Doğra\n2. Pişir\n\n'
      'Linkler\n🔗 https://ornek.test\n\n'
      'Püf noktası\n* Kısık ateş',
    );
  });

  testWidgets('diğer dillerdeki başlıklar tanınır', (tester) async {
    await ac(
      tester,
      TarifOlusturma(
        tarifData: tarif(
          aciklama: 'Zutaten\n* a\nFilling\n* b\nMasa\n* c\nSirop\n* d\n'
              'Instrucciones\n1. e\nMolho\n* f\nAstuces\n* g\nEnlaces\n🔗 h',
        ),
      ),
    );
    expect(bolumler(await kaydet(tester)).map((b) => b.$2), [
      'malzemeler', 'harc', 'hamur', 'serbet', //
      'yapilis', 'sos', 'puf_noktasi', 'linkler',
    ]);
  });

  testWidgets('bozuk JSON varsa düz metne dönülür', (tester) async {
    await ac(
      tester,
      TarifOlusturma(
        tarifData: tarif(aciklama: 'Malzemeler\n* su', bolumlerJson: '{bozuk'),
      ),
    );
    expect(bolumler(await kaydet(tester)).single.$3, ['su']);
  });

  testWidgets('yapay zekâ sonucu bölümlere çevrilir', (tester) async {
    await ac(
      tester,
      TarifOlusturma(
        tarifData: tarif(id: 0, ad: 'Baklava'),
        aiResultMap: const {
          'icindekiler': [
            {'bolum_adi': 'Hamur', 'malzemeler': ['un', 2]},
            {'bolum_adi': 'İç harcı', 'malzemeler': ['ceviz']},
            {'bolum_adi': 'Şerbeti', 'malzemeler': ['şeker']},
            {'bolum_adi': 'Domates sosu', 'malzemeler': ['domates']},
            {'bolum_adi': null, 'malzemeler': ['tuz']},
            {'bolum_adi': 'Boş', 'malzemeler': null},
          ],
          'adimlar': ['Aç', 'Pişir'],
          'puf_noktasi': 'Soğuk şerbet',
        },
      ),
    );
    final t = await kaydet(tester);

    expect(bolumler(t).map((b) => '${b.$1}|${b.$2}|${b.$3.join(',')}'), [
      'Hamur|hamur|un,2',
      'İç harcı|harc|ceviz',
      'Şerbeti|serbet|şeker',
      'Domates sosu|sos|domates',
      'recipe_section_ingredients|malzemeler|tuz',
      'recipe_section_instructions|yapilis|Aç,Pişir',
      'recipe_section_tips|puf_noktasi|Soğuk şerbet',
    ]);
    expect(t.tarif_adi, 'Baklava');
  });

  testWidgets('kimlik, klasör, favori ve buluttaki fotoğraflar korunur',
      (tester) async {
    await ac(
      tester,
      TarifOlusturma(
        tarifData: tarif(
          aciklama: 'Malzemeler\n* su',
          favori: true,
          resimler: ['https://ornek.test/a.jpg', 'https://ornek.test/b.jpg'],
        ),
      ),
    );
    await tester.tap(find.byTooltip('recipe_edit_delete_photo').first);
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, '  Yeni ad ');
    final t = await kaydet(tester);

    expect((t.tarif_id, t.klasor_id, t.isFavorite), (5, 3, true));
    expect(t.tarif_adi, 'Yeni ad');
    expect(t.tarif_resimler, ['https://ornek.test/b.jpg']);
  });

  testWidgets('yeni tarif Malzemeler bölümüyle açılır, eksikler uyarılır',
      (tester) async {
    await ac(tester, TarifOlusturma(tarifData: tarif(id: 0, ad: '')));
    expect(find.text('recipe_section_ingredients'), findsOneWidget);

    await tester.tap(find.text('recipe_edit_save_button'));
    await tester.pump();
    expect(find.text('recipe_edit_error_no_name'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Çay');
    await tester.tap(find.text('recipe_edit_save_button'));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(find.text('recipe_edit_error_no_item'), findsOneWidget);

    await tester.tap(find.byTooltip('recipe_edit_delete_section'));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.tap(find.text('recipe_edit_save_button'));
    await tester.pumpAndSettle();
    expect(find.text('recipe_edit_error_no_section'), findsOneWidget);
    expect(sonuc, isNull);
  });

  testWidgets('bölüm menüsünde olan bölüm yeniden sunulmaz', (tester) async {
    await ac(
      tester,
      TarifOlusturma(tarifData: tarif(aciklama: 'Malzemeler\n* su')),
    );
    await tester.tap(find.text('recipe_edit_add_section_button'));
    await tester.pumpAndSettle();
    expect(find.text('recipe_section_ingredients'), findsNothing);

    await tester.tap(find.text('recipe_section_links'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'https://ornek.test');
    expect(bolumler(await kaydet(tester)).map((b) => b.$2),
        ['malzemeler', 'linkler']);
  });

  testWidgets('madde düzenlenir ve silinir', (tester) async {
    await ac(
      tester,
      TarifOlusturma(tarifData: tarif(aciklama: 'Malzemeler\n* su\n* tuz')),
    );
    await tester.tap(find.text('su'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'süt');
    await tester.tap(find.text('common_save'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('recipe_edit_delete_item').last);
    await tester.pump();

    expect(bolumler(await kaydet(tester)).single.$3, ['süt']);
  });

  testWidgets('geri dönünce kaydedilmemiş değişiklik sorulur', (tester) async {
    await ac(
      tester,
      TarifOlusturma(tarifData: tarif(aciklama: 'Malzemeler\n* su')),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('recipe_edit_discard_title'), findsOneWidget);

    await tester.tap(find.text('recipe_edit_discard_keep'));
    await tester.pumpAndSettle();
    expect(find.text('recipe_edit_save_button'), findsOneWidget);
  });
}
