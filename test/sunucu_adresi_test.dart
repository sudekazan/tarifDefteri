import 'package:flutter_test/flutter_test.dart';
import 'package:tarif_defteri/services/ai_recipe_service.dart';

void main() {
  const verilen = String.fromEnvironment('API_ADRESI');

  test('adres verilmezse kendi sunucumuz, verilirse o kullanılır', () {
    expect(
      AiRecipeService.sunucuAdresi,
      verilen.isEmpty
          ? 'https://api.dijitaltarifdefteri.com.tr/api'
          : verilen,
    );
  });
}
