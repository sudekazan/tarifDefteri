import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Buluta kayıt ya da silme başarısız olunca `FirebaseService` bunu fırlatır.
/// Veri cihazda durur; kullanıcı uyarılır ve tekrar deneyebilir.
class BulutKayitHatasi implements Exception {
  const BulutKayitHatasi(this.neden);

  /// Asıl hata (ör. `FirebaseException`). Kullanıcıya gösterilmez.
  final Object neden;

  /// İnternet yokluğu hata sayılmaz: Firestore yazmayı sıraya alır ve
  /// bağlantı gelince kendisi gönderir.
  bool get cevrimdisi {
    final hata = neden;
    if (hata is FirebaseException) {
      return const {
        'unavailable',
        'network-request-failed',
        'retry-limit-exceeded',
      }.contains(hata.code);
    }
    return hata is SocketException || hata is TimeoutException;
  }

  @override
  String toString() => 'BulutKayitHatasi: $neden';
}

String klasorIsi(int klasorId) => 'klasor_$klasorId';
String tarifIsi(int klasorId, int tarifId) => 'tarif_${klasorId}_$tarifId';
String klasordekiTarifIsleri(int klasorId) => 'tarif_${klasorId}_';

/// Buluta yazma işlerini arkada çalıştırır ve başarısız olanları tekrar
/// denemek üzere tutar. Uyarıyı `BulutHataUyarisi` gösterir.
class BulutGonderici extends ChangeNotifier {
  static final BulutGonderici ornek = BulutGonderici();

  final Map<String, Future<void> Function()> _basarisizlar = {};
  final Map<String, int> _sonSira = {};
  int _sira = 0;

  bool get basarisizVar => _basarisizlar.isNotEmpty;

  /// [islem]i çalıştırır; hata fırlatmaz. [is_] aynı kaydı gösteren addır:
  /// aynı kayda sonradan başlayan iş öncekinin yerine geçer, böylece tekrar
  /// denemede eski hali yenisinin üstüne yazılmaz. Klasör silinirken
  /// [gecersizKilinan] ile o klasördeki tariflerin bekleyen işleri de düşer.
  Future<void> gonder(
    String is_,
    Future<void> Function() islem, {
    String? gecersizKilinan,
  }) async {
    if (gecersizKilinan != null) {
      _basarisizlar.removeWhere((ad, _) => ad.startsWith(gecersizKilinan));
      _sonSira.removeWhere((ad, _) => ad.startsWith(gecersizKilinan));
    }
    final sira = ++_sira;
    _sonSira[is_] = sira;
    _basarisizlar.remove(is_);
    try {
      await islem();
      if (_sonSira[is_] == sira) _sonSira.remove(is_);
    } catch (e) {
      debugPrint('Buluta gönderilemedi ($is_): $e');
      if (_sonSira[is_] != sira) return;
      _sonSira.remove(is_);
      if (e is BulutKayitHatasi && e.cevrimdisi) return;
      _basarisizlar[is_] = islem;
      notifyListeners();
    }
  }

  /// Başarısız işlerin hepsini yeniden dener.
  Future<void> tekrarDene() async {
    final isler = Map.of(_basarisizlar);
    await Future.wait([
      for (final MapEntry(:key, :value) in isler.entries) gonder(key, value),
    ]);
  }

  /// Çıkışta çağrılır: bir hesabın bekleyen işi sonraki hesaba yazılmasın.
  void temizle() {
    _basarisizlar.clear();
    _sonSira.clear();
  }
}
