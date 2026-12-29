import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

// "demo-" ile başlayan proje kimliği yalnızca emülatörde çalışır; canlı
// veriye bağlanamaz.
export const PROJE = process.env.GCLOUD_PROJECT ?? 'demo-tarifly';

export const AYSE = 'ayse';
export const BURAK = 'burak';

/** Kural dosyasını okur; ortam değişkeni verilirse o dosyayı kullanır. */
export function kuralOku(degisken, varsayilan) {
  const yol = process.env[degisken]
    ?? fileURLToPath(new URL(varsayilan, import.meta.url));
  return readFileSync(yol, 'utf8');
}
