// Ödüllü reklam ("+1 hak") doğrulaması.
//
// AdMob, reklam izlenince sunucumuza imzalı bir istek gönderir (sunucu tarafı
// doğrulama, SSV). Uygulamanın ürettiği tek kullanımlık ödül kodu bu istekte
// custom_data alanında gelir. Aynı kodla en fazla bir hak verilir.
const crypto = require('node:crypto');

const ANAHTAR_ADRESI = 'https://www.gstatic.com/admob/reward/verifier-keys.json';
const ANAHTAR_OMRU_MS = 24 * 60 * 60 * 1000;
// Bilinmeyen anahtar numarası gelince liste en çok bu sıklıkta yenilenir.
const EN_SIK_YENILEME_MS = 60 * 1000;

// Android ve iOS ödüllü reklam birimlerimiz (lib/services/ad_service.dart).
// Google her yayıncının isteğini aynı anahtarla imzalar; başkasının reklam
// biriminden gelen geçerli imza bizde hak kazandırmamalı.
const REKLAM_BIRIMLERI = new Set(['3790306779', '8510392826']);

const odulKoduGecerli = (kod) => typeof kod === 'string' && /^[a-f0-9]{32}$/.test(kod);

/** Google'ın açık anahtarlarını getirir ve saklar. */
function anahtarDeposu(getir = fetch) {
    let anahtarlar = new Map();
    let alinma = 0;

    return async function anahtarBul(kimlik) {
        const yas = Date.now() - alinma;
        const eksik = !anahtarlar.has(kimlik) && yas > EN_SIK_YENILEME_MS;
        if (yas > ANAHTAR_OMRU_MS || eksik) {
            const yanit = await getir(ANAHTAR_ADRESI, { signal: AbortSignal.timeout(5000) });
            if (!yanit.ok) throw new Error(`AdMob anahtarları alınamadı: ${yanit.status}`);
            const { keys } = await yanit.json();
            anahtarlar = new Map(keys.map((k) => [String(k.keyId), k.pem]));
            alinma = Date.now();
        }
        return anahtarlar.get(kimlik);
    };
}

/**
 * AdMob isteğinin imzasını doğrular. [sorgu], adresin "?" sonrasındaki ham
 * hâlidir. İmza geçerliyse alanları, değilse null döndürür.
 */
async function imzaliIstegiCoz(sorgu, anahtarBul) {
    const imzaBasi = sorgu.indexOf('&signature=');
    if (imzaBasi < 1) return null;

    const alanlar = new URLSearchParams(sorgu);
    const adlar = [...alanlar.keys()];
    // Aynı alan iki kez gelirse hangisinin imzalı olduğu belirsizdir.
    if (new Set(adlar).size !== adlar.length) return null;
    // İmzalı bölümden sonra yalnızca imza ve anahtar numarası gelebilir.
    if (adlar.slice(-2).join() !== 'signature,key_id') return null;

    const pem = await anahtarBul(alanlar.get('key_id'));
    if (!pem) return null;

    const icerik = sorgu.slice(0, imzaBasi);
    const imza = Buffer.from(alanlar.get('signature'), 'base64url');
    const adaylar = [icerik];
    try {
        // Google'ın örnek kodu imzayı çözülmüş (%20 → boşluk) metinle karşılaştırır.
        adaylar.push(decodeURIComponent(icerik));
    } catch { /* bozuk kodlama: yalnızca ham metin denenir */ }

    const gecerli = adaylar.some((metin) => crypto.verify('sha256', Buffer.from(metin), pem, imza));
    return gecerli ? Object.fromEntries(alanlar) : null;
}

const odulBelgesi = (db, kod) => db.collection('adRewards').doc(kod);

/** İmzası doğrulanmış ödülü kaydeder. Tekrar gelen istek bir şey değiştirmez. */
async function oduluKaydet(db, kod, islemNo) {
    const ref = odulBelgesi(db, kod);
    return db.runTransaction(async (tx) => {
        const snap = await tx.get(ref);
        if (snap.exists && snap.data().dogrulandi) return 'tekrar';
        tx.set(ref, { dogrulandi: true, islemNo, dogrulanma: new Date() }, { merge: true });
        return 'kaydedildi';
    });
}

/** AdMob isteği uygulamanınkinden biraz geç gelebilir; kısa süre bekler. */
async function oduluBekle(db, kod, { deneme = 6, aralikMs = 1000 } = {}) {
    for (let i = 0; i < deneme; i++) {
        const snap = await odulBelgesi(db, kod).get();
        if (snap.exists) return;
        await new Promise((resolve) => setTimeout(resolve, aralikMs));
    }
}

/**
 * Haftalık belgeye +1 ek hak yazar.
 * durum: 'verildi' | 'sinir' (haftalık sınır) | 'tekrar' (kod kullanılmış) |
 * 'kanitsiz' ([zorunlu] iken doğrulanmış ödül yok).
 */
async function bonusVer({ db, slot, kod, zorunlu, haftalikSinir }) {
    const odulRef = kod ? odulBelgesi(db, kod) : null;

    return db.runTransaction(async (tx) => {
        const snap = await tx.get(slot.docRef);
        const odulSnap = odulRef ? await tx.get(odulRef) : null;
        const odul = odulSnap?.exists ? odulSnap.data() : {};

        if (odul.kullanildi) return { durum: 'tekrar' };
        if (zorunlu && !odul.dogrulandi) return { durum: 'kanitsiz' };

        const data = snap.exists ? snap.data() : {};
        const bonusTotal = data.bonusTotal || 0;
        if (bonusTotal >= haftalikSinir) return { durum: 'sinir' };

        const yeniBonus = (data[slot.bonusField] || 0) + 1;
        tx.set(slot.docRef, {
            [slot.bonusField]: yeniBonus,
            bonusTotal: bonusTotal + 1,
            updatedAt: new Date(),
        }, { merge: true });
        if (odulRef) tx.set(odulRef, { kullanildi: true, kullanilma: new Date() }, { merge: true });

        const kalan = slot.baseLimit + yeniBonus - (data[slot.countField] || 0);
        return { durum: 'verildi', remaining: Math.max(0, kalan) };
    });
}

module.exports = {
    REKLAM_BIRIMLERI,
    anahtarDeposu,
    bonusVer,
    imzaliIstegiCoz,
    odulKoduGecerli,
    oduluBekle,
    oduluKaydet,
};
