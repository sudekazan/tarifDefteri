import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteObject, getBytes, listAll, ref, uploadBytes } from 'firebase/storage';
import { AYSE, BURAK, PROJE, kuralOku } from './ortam.js';

const KLASOR = `users/${AYSE}/recipes`;
const FOTO = `${KLASOR}/1.jpg`;
const icerik = new Uint8Array([1, 2, 3]);
const jpeg = { contentType: 'image/jpeg' };

let ortam;
const uygulama = (uid) => ortam.authenticatedContext(uid).storage();
const girissiz = () => ortam.unauthenticatedContext().storage();

before(async () => {
  ortam = await initializeTestEnvironment({
    projectId: PROJE,
    storage: { rules: kuralOku('STORAGE_KURALLARI', '../storage.rules') },
  });
});

beforeEach(async () => {
  await ortam.withSecurityRulesDisabled(async (yonetici) => {
    await uploadBytes(ref(yonetici.storage(), FOTO), icerik, jpeg);
  });
});

after(() => ortam?.cleanup());

test('kendi fotoğrafımı yükler, okur, listeler ve silerim', async () => {
  const depo = uygulama(AYSE);
  await assertSucceeds(uploadBytes(ref(depo, `${KLASOR}/2.jpg`), icerik, jpeg));
  await assertSucceeds(getBytes(ref(depo, FOTO)));
  // Hesap silinirken önce users/{uid} klasörü listelenir.
  await assertSucceeds(listAll(ref(depo, `users/${AYSE}`)));
  await assertSucceeds(listAll(ref(depo, KLASOR)));
  await assertSucceeds(deleteObject(ref(depo, FOTO)));
});

// Paylaşılan tarifteki fotoğraflar indirme adresindeki gizli kodla açılır;
// o adres bu kurallara takılmaz.
for (const [kim, baglan] of [
  ['başka bir kullanıcı', () => uygulama(BURAK)],
  ['giriş yapmamış biri', girissiz],
]) {
  describe(kim, () => {
    test('fotoğrafımı okuyamaz', async () => {
      await assertFails(getBytes(ref(baglan(), FOTO)));
    });

    test('fotoğraflarımı listeleyemez', async () => {
      await assertFails(listAll(ref(baglan(), KLASOR)));
    });

    test('klasörüme fotoğraf yükleyemez', async () => {
      await assertFails(uploadBytes(ref(baglan(), `${KLASOR}/3.jpg`), icerik, jpeg));
    });

    test('fotoğrafımın üstüne yazamaz', async () => {
      await assertFails(uploadBytes(ref(baglan(), FOTO), icerik, jpeg));
    });

    test('fotoğrafımı silemez', async () => {
      await assertFails(deleteObject(ref(baglan(), FOTO)));
    });
  });
}
