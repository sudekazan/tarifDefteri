// Firestore sınıfları "sealed" işaretli; sahteleri yalnızca testte kullanılır.
// ignore_for_file: subtype_of_sealed_class
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class _SahteKullanici extends Fake implements User {
  @override
  String get uid => 'ayse';
}

class SahteAuth extends Fake implements FirebaseAuth {
  @override
  User? get currentUser => _SahteKullanici();
}

/// Bellekte duran küçük Firestore. [hata] doluysa her yazma onu fırlatır.
class SahteFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> belgeler = {};
  Object? hata;

  /// Doluysa bu kadar sunucu yazmasından sonra bağlantı kopar.
  int? kalanYazma;

  void yazmaDene() {
    final h = hata;
    if (h != null) throw h;
    final kalan = kalanYazma;
    if (kalan == null) return;
    if (kalan == 0) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'aborted');
    }
    kalanYazma = kalan - 1;
  }

  @override
  WriteBatch batch() => _SahteParti(this);

  @override
  CollectionReference<Map<String, dynamic>> collection(String yol) =>
      _SahteKoleksiyon(this, yol);
}

class _SahteKoleksiyon extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _SahteKoleksiyon(this.db, this.yol);

  final SahteFirestore db;
  final String yol;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      _SahteBelge(db, '$yol/$id');

  @override
  Query<Map<String, dynamic>> where(
    Object alan, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) =>
      _SahteSorgu(db, yol, alan, isEqualTo);
}

class _SahteSorgu extends Fake implements Query<Map<String, dynamic>> {
  _SahteSorgu(this.db, this.yol, this.alan, this.deger);

  final SahteFirestore db;
  final String yol;
  final Object alan;
  final Object? deger;

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? secenek]) async =>
      _SahteSonuc([
        for (final MapEntry(:key, :value) in db.belgeler.entries)
          if (key.startsWith('$yol/') && value[alan] == deger)
            _SahteBelgeKaydi(_SahteBelge(db, key)),
      ]);
}

class _SahteSonuc extends Fake implements QuerySnapshot<Map<String, dynamic>> {
  _SahteSonuc(this.docs);

  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
}

class _SahteBelgeKaydi extends Fake
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _SahteBelgeKaydi(this.reference);

  @override
  final DocumentReference<Map<String, dynamic>> reference;
}

/// Gerçeği gibi: ya hepsi yazılır ya hiçbiri; en fazla 500 işlem alır.
class _SahteParti extends Fake implements WriteBatch {
  _SahteParti(this.db);

  final SahteFirestore db;
  final List<String> _silinecekler = [];

  @override
  void delete(DocumentReference belge) =>
      _silinecekler.add((belge as _SahteBelge).yol);

  @override
  Future<void> commit() async {
    if (_silinecekler.length > 500) throw ArgumentError('Parti sınırı aşıldı');
    db.yazmaDene();
    _silinecekler.forEach(db.belgeler.remove);
  }
}

class _SahteBelge extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _SahteBelge(this.db, this.yol);

  final SahteFirestore db;
  final String yol;

  @override
  CollectionReference<Map<String, dynamic>> collection(String ad) =>
      _SahteKoleksiyon(db, '$yol/$ad');

  @override
  Future<void> set(Map<String, dynamic> veri, [SetOptions? secenek]) async {
    db.yazmaDene();
    db.belgeler[yol] = {...?db.belgeler[yol], ...veri};
  }

  @override
  Future<void> update(Map<Object, Object?> veri) async {
    db.yazmaDene();
    if (!db.belgeler.containsKey(yol)) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
    }
    db.belgeler[yol]!.addAll(veri.cast<String, dynamic>());
  }

  @override
  Future<void> delete() async {
    db.yazmaDene();
    db.belgeler.remove(yol);
  }
}
