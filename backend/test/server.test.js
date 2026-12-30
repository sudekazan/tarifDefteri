const { after, before, describe, test } = require('node:test');
const assert = require('node:assert/strict');
const { execFile, spawn } = require('node:child_process');
const net = require('node:net');
const path = require('node:path');
const { promisify } = require('node:util');

const KOK = path.join(__dirname, '..');

function bosPort() {
    return new Promise((resolve, reject) => {
        const gecici = net.createServer();
        gecici.once('error', reject);
        gecici.listen(0, () => {
            const { port } = gecici.address();
            gecici.close(() => resolve(port));
        });
    });
}

/**
 * Sunucuyu ayrı süreçte açar. Anahtarlar bilerek sahte ya da boştur: dotenv
 * tanımlı değişkenin üstüne yazmadığı için .env içindeki gerçek anahtarlar
 * kullanılmaz ve testler dış servislere gitmez.
 */
async function sunucuBaslat() {
    const port = await bosPort();
    const adres = `http://127.0.0.1:${port}`;
    const surec = spawn(process.execPath, ['server.js'], {
        cwd: KOK,
        env: {
            ...process.env,
            PORT: String(port),
            OPENROUTER_API_KEY: 'test',
            REVENUECAT_SECRET_KEY: '',
            FIREBASE_SERVICE_ACCOUNT_JSON: '',
        },
        stdio: ['ignore', 'ignore', 'pipe'],
    });
    let hata = '';
    surec.stderr.on('data', (parca) => { hata += parca; });

    for (let i = 0; i < 100; i++) {
        if (surec.exitCode !== null) break;
        try {
            await fetch(`${adres}/health`);
            return { adres, kapat: () => surec.kill() };
        } catch {
            await new Promise((resolve) => setTimeout(resolve, 100));
        }
    }
    surec.kill();
    throw new Error(`Sunucu açılmadı:\n${hata}`);
}

describe('sunucu', () => {
    let sunucu;
    before(async () => { sunucu = await sunucuBaslat(); });
    after(() => sunucu?.kapat());

    test('sağlık adresi yanıt verir', async () => {
        const yanit = await fetch(`${sunucu.adres}/health`);
        assert.equal(yanit.status, 200);
        assert.equal((await yanit.json()).status, 'ok');
    });

    test('gizlilik ve kullanım koşulları sayfaları sunulur', async () => {
        for (const sayfa of ['privacy.html', 'terms.html']) {
            const yanit = await fetch(`${sunucu.adres}/${sayfa}`);
            assert.equal(yanit.status, 200, sayfa);
        }
    });

    test('site ve app-ads.txt sunulur', async () => {
        for (const yol of ['/', '/app-ads.txt']) {
            assert.equal((await fetch(sunucu.adres + yol)).status, 200, yol);
        }
    });

    for (const yol of [
        '/api/generate-recipe',
        '/api/suggest-recipes',
        '/api/grant-bonus-ai-use',
    ]) {
        for (const [durum, basliklar] of [
            ['giriş yapmadan', {}],
            ['geçersiz girişle', { Authorization: 'Bearer gecersiz' }],
        ]) {
            test(`${yol} ${durum} reddedilir`, async () => {
                const yanit = await fetch(sunucu.adres + yol, {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json', ...basliklar },
                    body: '{}',
                });
                assert.equal(yanit.status, 401);
                assert.equal((await yanit.json()).success, false);
            });
        }
    }
});

describe('AdMob ödül bildirimi', () => {
    let sunucu;
    before(async () => { sunucu = await sunucuBaslat(); });
    after(() => sunucu?.kapat());

    test('imzasız istek reddedilir', async () => {
        for (const sorgu of ['', '?ad_unit=3790306779&custom_data=' + 'a'.repeat(32)]) {
            const yanit = await fetch(`${sunucu.adres}/api/admob-odul${sorgu}`);
            assert.equal(yanit.status, 403);
        }
    });
});

describe('IP sınırı', () => {
    let sunucu;
    before(async () => { sunucu = await sunucuBaslat(); });
    after(() => sunucu?.kapat());

    test('kullanıcıları birbirinden ayırır', async () => {
        await promisify(execFile)('bash', ['test_ip_limit.sh', sunucu.adres], { cwd: KOK });
    });
});
