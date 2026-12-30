import 'package:flutter/foundation.dart';

/// `debugPrint` adına rağmen mağaza sürümünde de cihaz günlüğüne yazar.
/// Hata metinleri, dosya yolları ve kimlikler orada görünmesin diye
/// geliştirme dışında kapatılır. Açılışta bir kez çağrılır.
void surumdeGunlukleriKapat({
  @visibleForTesting bool gelistirme = kDebugMode,
}) {
  if (gelistirme) return;
  debugPrint = (String? mesaj, {int? wrapWidth}) {};
}
