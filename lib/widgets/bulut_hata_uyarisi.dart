import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../services/bulut_gonderici.dart';
import 'kil/kil_bildirim.dart';

/// Buluta kayıt başarısız olunca, hangi sayfada olunursa olunsun
/// "Tekrar dene" düğmeli uyarı gösterir. Ana sayfayı sarar.
class BulutHataUyarisi extends StatefulWidget {
  BulutHataUyarisi({super.key, BulutGonderici? gonderici, required this.child})
      : gonderici = gonderici ?? BulutGonderici.ornek;

  final BulutGonderici gonderici;
  final Widget child;

  @override
  State<BulutHataUyarisi> createState() => _BulutHataUyarisiState();
}

class _BulutHataUyarisiState extends State<BulutHataUyarisi> {
  bool _gorunuyor = false;

  @override
  void initState() {
    super.initState();
    widget.gonderici.addListener(_uyar);
  }

  @override
  void dispose() {
    widget.gonderici.removeListener(_uyar);
    super.dispose();
  }

  void _uyar() {
    // Art arda gelen hatalar tek uyarıda toplanır; düğme hepsini dener.
    if (!mounted || _gorunuyor || !widget.gonderici.basarisizVar) return;
    _gorunuyor = true;
    KilBildirim.goster(
      context,
      'cloud_save_error'.tr(),
      tur: KilBildirimTuru.hata,
      eylemEtiketi: 'cloud_save_retry'.tr(),
      onEylem: () {
        _gorunuyor = false;
        unawaited(widget.gonderici.tekrarDene());
      },
    ).closed.then((_) => _gorunuyor = false);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
