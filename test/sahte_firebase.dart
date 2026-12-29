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

  void yazmaDene() {
    final h = hata;
    if (h != null) throw h;
  }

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
