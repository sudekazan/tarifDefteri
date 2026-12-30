const { beforeEach, describe, test } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const odul = require('../odul');

const KOD = 'a'.repeat(32);
const { publicKey, privateKey } = crypto.generateKeyPairSync('ec', { namedCurve: 'P-256' });
const pem = publicKey.export({ type: 'spki', format: 'pem' });
const anahtarBul = async (kimlik) => (kimlik === '1' ? pem : undefined);

const ICERIK = `ad_network=1&ad_unit=3790306779&custom_data=${KOD}&reward_amount=1&reward_item=hak&timestamp=1&transaction_id=t1`;
const imzala = (metin) => crypto.sign('sha256', Buffer.from(metin), privateKey).toString('base64url');
const imzali = (icerik, imzalanan = icerik, kimlik = '1') => `${icerik}&signature=${imzala(imzalanan)}&key_id=${kimlik}`;

/** Bellekte duran, yalnızca burada gerekenleri bilen küçük Firestore. */
function sahteDb() {
    const belgeler = new Map();
    const ref = (yol) => ({ yol, get: async () => oku(yol) });
    const oku = (yol) => ({ exists: belgeler.has(yol), data: () => belgeler.get(yol) });
    return {
        belgeler,
        collection: (ad) => ({ doc: (id) => ref(`${ad}/${id}`) }),
        runTransaction: (islem) => islem({
            get: async (r) => oku(r.yol),
            set: (r, veri) => belgeler.set(r.yol, { ...belgeler.get(r.yol), ...veri }),
        }),
    };
}

describe('AdMob imzası', () => {
    test('geçerli imza alanları döndürür', async () => {
        const istek = await odul.imzaliIstegiCoz(imzali(ICERIK), anahtarBul);
        assert.equal(istek.custom_data, KOD);
        assert.equal(istek.transaction_id, 't1');
    });

    test('kodlanmış alan, çözülmüş metnin imzasıyla da geçer', async () => {
        const ham = ICERIK.replace('reward_item=hak', 'reward_item=ek%20hak');
        assert.ok(await odul.imzaliIstegiCoz(imzali(ham, decodeURIComponent(ham)), anahtarBul));
        assert.ok(await odul.imzaliIstegiCoz(imzali(ham), anahtarBul));
    });

    for (const [ad, sorgu] of [
        ['imzasız istek', ICERIK],
        ['boş istek', ''],
        ['değiştirilmiş alan', imzali(ICERIK).replace(KOD, 'b'.repeat(32))],
        ['bilinmeyen anahtar', imzali(ICERIK, ICERIK, '2')],
        ['bozuk imza', `${ICERIK}&signature=AAAA&key_id=1`],
        ['imzadan sonra eklenen alan', `${imzali(ICERIK)}&custom_data2=x`],
        ['iki kez gelen alan', imzali(`${ICERIK}&ad_unit=3790306779`)],
    ]) {
        test(`${ad} reddedilir`, async () => {
            assert.equal(await odul.imzaliIstegiCoz(sorgu, anahtarBul), null);
        });
    }

    test('anahtar listesi saklanır, her istekte yeniden indirilmez', async () => {
        let indirme = 0;
        const bul = odul.anahtarDeposu(async () => {
            indirme++;
            return { ok: true, json: async () => ({ keys: [{ keyId: 1, pem }] }) };
        });
        assert.equal(await bul('1'), pem);
        assert.equal(await bul('1'), pem);
        assert.equal(await bul('99'), undefined);
        assert.equal(indirme, 1);
    });
});

describe('ek hak', () => {
    let db;
    let slot;
    beforeEach(() => {
        db = sahteDb();
        slot = {
            docRef: db.collection('aiUsageWeekly').doc('u1'),
            countField: 'count_dish_name',
            bonusField: 'bonus_dish_name',
            baseLimit: 5,
        };
        db.belgeler.set('aiUsageWeekly/u1', { count_dish_name: 5 });
    });
    const ver = (secenek) => odul.bonusVer({ db, slot, haftalikSinir: 3, zorunlu: false, ...secenek });

    test('doğrulanmış reklam bir hak kazandırır', async () => {
        await odul.oduluKaydet(db, KOD, 't1');
        assert.deepEqual(await ver({ kod: KOD, zorunlu: true }), { durum: 'verildi', remaining: 1 });
    });

    test('aynı ödül kodu ikinci kez kullanılamaz', async () => {
        for (const zorunlu of [false, true]) {
            const kod = (zorunlu ? 'c' : 'd').repeat(32);
            await odul.oduluKaydet(db, kod, 't1');
            assert.equal((await ver({ kod, zorunlu })).durum, 'verildi');
            assert.equal((await ver({ kod, zorunlu })).durum, 'tekrar');
        }
    });

    test('AdMob bildirimi tekrarlanınca yeni hak doğmaz', async () => {
        assert.equal(await odul.oduluKaydet(db, KOD, 't1'), 'kaydedildi');
        await ver({ kod: KOD, zorunlu: true });
        assert.equal(await odul.oduluKaydet(db, KOD, 't1'), 'tekrar');
        assert.equal((await ver({ kod: KOD, zorunlu: true })).durum, 'tekrar');
    });

    test('zorunluyken kanıtsız istek reddedilir', async () => {
        assert.equal((await ver({ zorunlu: true })).durum, 'kanitsiz');
        assert.equal((await ver({ kod: KOD, zorunlu: true })).durum, 'kanitsiz');
        assert.equal(db.belgeler.get('aiUsageWeekly/u1').bonusTotal, undefined);
    });

    test('geçiş süresinde eski sürüm hak almaya devam eder', async () => {
        assert.equal((await ver({})).durum, 'verildi');
    });

    test('geçişte bildirim geç gelse de aynı kod ikinci hak vermez', async () => {
        assert.equal((await ver({ kod: KOD })).durum, 'verildi');
        await odul.oduluKaydet(db, KOD, 't1');
        assert.equal((await ver({ kod: KOD })).durum, 'tekrar');
    });

    test('haftalık sınır aşılmaz', async () => {
        for (let i = 0; i < 3; i++) assert.equal((await ver({})).durum, 'verildi');
        assert.equal((await ver({})).durum, 'sinir');
    });
});
