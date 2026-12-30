import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  collectionGroup,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  limit,
  query,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';
import { AYSE, BURAK, PROJE, kuralOku } from './ortam.js';

const KOD = 'aB3dE5gH';
const YENI_KOD = 'kM7nP9qR';

// Alanlar: lib/services/firebase_service.dart, saveTarifToFirebase.
const tarif = {
  tarif_id: 1,
  tarif_adi: 'Mercimek çorbası',
  tarif_aciklama: 'Mercimeği yıka.',
  tarif_aciklama_json: null,
  tarif_resimler: [],
  klasor_id: 7,
  isFavorite: false,
  updatedAt: 1,
};

// Alanlar: saveKlasorToFirebase.
const klasor = { klasor_id: 7, klasor_adi: 'Çorbalar', iconCode: 1, updatedAt: 1 };

// Alanlar: lib/services/tarif_paylasim_service.dart, paylasimBelgesi.
const paylasim = (sahipUid) => ({
  sahipUid,
  tarifId: 1,
  ad: 'Mercimek çorbası',
  aciklama: 'Mercimeği yıka.',
  bolumler: [],
  resimler: [],
  dil: 'tr',
});

let ortam;
const uygulama = (uid) => ortam.authenticatedContext(uid).firestore();
const girissiz = () => ortam.unauthenticatedContext().firestore();

before(async () => {
  ortam = await initializeTestEnvironment({
    projectId: PROJE,
    firestore: { rules: kuralOku('FIRESTORE_KURALLARI', '../firestore.rules') },
  });
});

beforeEach(async () => {
  await ortam.clearFirestore();
  await ortam.withSecurityRulesDisabled(async (yonetici) => {
    const db = yonetici.firestore();
    await setDoc(doc(db, `users/${AYSE}`), { ad: 'Ayşe' });
    await setDoc(doc(db, `users/${AYSE}/tarifler/7_1`), tarif);
    await setDoc(doc(db, `users/${AYSE}/klasorler/7`), klasor);
    await setDoc(doc(db, `paylasilanTarifler/${KOD}`), paylasim(AYSE));
    await setDoc(doc(db, `aiUsage/${AYSE}_2026-12-29`), { count: 1 });
    await setDoc(doc(db, `aiUsageWeekly/${AYSE}_2026-12-28`), { count: 1 });
    await setDoc(doc(db, 'aiSuggestions/oneri1'), { uid: AYSE });
    await setDoc(doc(db, 'adRewards/odul1'), { dogrulandi: true });
  });
});

after(() => ortam?.cleanup());

describe('kendi defterim', () => {
  test('tarifimi okur, listeler, yazar ve silerim', async () => {
    const db = uygulama(AYSE);
    const tarifler = collection(db, `users/${AYSE}/tarifler`);
    await assertSucceeds(getDoc(doc(tarifler, '7_1')));
    await assertSucceeds(getDocs(query(tarifler, where('klasor_id', '==', 7))));
    await assertSucceeds(setDoc(doc(tarifler, '7_2'), { ...tarif, tarif_id: 2 }));
    await assertSucceeds(setDoc(doc(tarifler, '7_1'), tarif, { merge: true }));
    await assertSucceeds(deleteDoc(doc(tarifler, '7_1')));
  });

  test('klasörümü okur, listeler, yazar ve silerim', async () => {
    const db = uygulama(AYSE);
    const klasorler = collection(db, `users/${AYSE}/klasorler`);
    await assertSucceeds(getDocs(klasorler));
    await assertSucceeds(setDoc(doc(klasorler, '8'), { ...klasor, klasor_id: 8 }));
    await assertSucceeds(setDoc(doc(klasorler, '7'), klasor, { merge: true }));
    await assertSucceeds(deleteDoc(doc(klasorler, '7')));
  });

  test('hesabımı silerken kullanıcı belgemi silebilirim', async () => {
    await assertSucceeds(deleteDoc(doc(uygulama(AYSE), `users/${AYSE}`)));
  });
});

for (const [kim, baglan] of [
  ['başka bir kullanıcı', () => uygulama(BURAK)],
  ['giriş yapmamış biri', girissiz],
]) {
  describe(kim, () => {
    test('tarifimi okuyamaz', async () => {
      await assertFails(getDoc(doc(baglan(), `users/${AYSE}/tarifler/7_1`)));
    });

    test('tariflerimi listeleyemez', async () => {
      await assertFails(getDocs(collection(baglan(), `users/${AYSE}/tarifler`)));
    });

    test('bütün kullanıcıların tariflerini birden arayamaz', async () => {
      await assertFails(getDocs(collectionGroup(baglan(), 'tarifler')));
    });

    test('defterime tarif ekleyemez', async () => {
      await assertFails(setDoc(doc(baglan(), `users/${AYSE}/tarifler/7_9`), tarif));
    });

    test('tarifimi değiştiremez', async () => {
      await assertFails(
        updateDoc(doc(baglan(), `users/${AYSE}/tarifler/7_1`), { tarif_adi: 'x' }),
      );
    });

    test('tarifimi silemez', async () => {
      await assertFails(deleteDoc(doc(baglan(), `users/${AYSE}/tarifler/7_1`)));
    });

    test('klasörümü okuyamaz', async () => {
      await assertFails(getDoc(doc(baglan(), `users/${AYSE}/klasorler/7`)));
    });

    test('klasörümü değiştiremez', async () => {
      await assertFails(
        updateDoc(doc(baglan(), `users/${AYSE}/klasorler/7`), { klasor_adi: 'x' }),
      );
    });

    test('klasörümü silemez', async () => {
      await assertFails(deleteDoc(doc(baglan(), `users/${AYSE}/klasorler/7`)));
    });

    test('kullanıcı belgemi okuyamaz', async () => {
      await assertFails(getDoc(doc(baglan(), `users/${AYSE}`)));
    });

    test('kullanıcı belgemi silemez', async () => {
      await assertFails(deleteDoc(doc(baglan(), `users/${AYSE}`)));
    });
  });
}

// Bu koleksiyonlara yalnızca sunucu (backend/server.js) yazar. Sahibi bile
// uygulamadan erişemez; yoksa kendi hakkını sıfırlayabilirdi.
describe('yalnızca sunucunun koleksiyonları', () => {
  for (const yol of [
    `aiUsage/${AYSE}_2026-12-29`,
    `aiUsageWeekly/${AYSE}_2026-12-28`,
    'aiSuggestions/oneri1',
    'adRewards/odul1',
  ]) {
    const koleksiyon = yol.split('/')[0];

    test(`${koleksiyon} uygulamadan okunamaz`, async () => {
      await assertFails(getDoc(doc(uygulama(AYSE), yol)));
    });

    test(`${koleksiyon} uygulamadan oluşturulamaz`, async () => {
      await assertFails(
        setDoc(doc(uygulama(AYSE), `${koleksiyon}/${AYSE}_yeni`), { count: 0 }),
      );
    });

    test(`${koleksiyon} uygulamadan değiştirilemez`, async () => {
      await assertFails(updateDoc(doc(uygulama(AYSE), yol), { count: 0 }));
    });

    test(`${koleksiyon} uygulamadan silinemez`, async () => {
      await assertFails(deleteDoc(doc(uygulama(AYSE), yol)));
    });
  }
});

describe('linkle paylaşılan tarif', () => {
  test('linki olan herkes okur', async () => {
    await assertSucceeds(getDoc(doc(girissiz(), `paylasilanTarifler/${KOD}`)));
  });

  test('paylaşılan tariflerin tamamı listelenemez', async () => {
    await assertFails(getDocs(collection(girissiz(), 'paylasilanTarifler')));
    await assertFails(getDocs(collection(uygulama(BURAK), 'paylasilanTarifler')));
  });

  test('kendi paylaşımımı bulur, oluşturur, günceller ve silerim', async () => {
    const paylasilanlar = collection(uygulama(AYSE), 'paylasilanTarifler');
    await assertSucceeds(getDocs(query(
      paylasilanlar,
      where('sahipUid', '==', AYSE),
      where('tarifId', '==', 1),
      limit(1),
    )));
    await assertSucceeds(setDoc(doc(paylasilanlar, YENI_KOD), paylasim(AYSE)));
    await assertSucceeds(
      setDoc(doc(paylasilanlar, KOD), paylasim(AYSE), { merge: true }),
    );
    await assertSucceeds(deleteDoc(doc(paylasilanlar, KOD)));
  });

  test('giriş yapmadan paylaşılamaz', async () => {
    await assertFails(
      setDoc(doc(girissiz(), `paylasilanTarifler/${YENI_KOD}`), paylasim(AYSE)),
    );
  });

  test('başkasının adına paylaşılamaz', async () => {
    await assertFails(
      setDoc(doc(uygulama(BURAK), `paylasilanTarifler/${YENI_KOD}`), paylasim(AYSE)),
    );
  });

  test('başkasının paylaşımı değiştirilemez ve üstüne alınamaz', async () => {
    const belge = doc(uygulama(BURAK), `paylasilanTarifler/${KOD}`);
    await assertFails(updateDoc(belge, { ad: 'x' }));
    await assertFails(setDoc(belge, paylasim(BURAK)));
  });

  test('başkasının paylaşımı silinemez', async () => {
    await assertFails(deleteDoc(doc(uygulama(BURAK), `paylasilanTarifler/${KOD}`)));
  });
});
