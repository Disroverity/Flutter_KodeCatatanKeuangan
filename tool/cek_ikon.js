#!/usr/bin/env node
/**
 * Memeriksa file ikon PNG sebelum dipakai flutter_launcher_icons (tanpa dependensi).
 *
 *   node tool/cek_ikon.js assets/icon/icon.png                         ikon utama (bentuk persegi penuh)
 *   node tool/cek_ikon.js --foreground assets/icon/icon_foreground.png  lapisan depan "adaptive icon"
 *
 * Mode --foreground juga memeriksa "zona aman": Android menutup ikon dengan bentuk bulat/squircle,
 * sehingga isi di luar lingkaran berdiameter 66/108 dari kanvas bisa terpotong.
 */
'use strict';
const fs = require('fs');
const zlib = require('zlib');

const args = process.argv.slice(2);
const FOREGROUND = args.includes('--foreground');
const berkas = args.find((a) => !a.startsWith('--'));
if (!berkas || !fs.existsSync(berkas)) { console.error('Pemakaian: node tool/cek_ikon.js [--foreground] <file.png>'); process.exit(2); }

const buf = fs.readFileSync(berkas);
const SIG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
const ok = (t) => console.log('  ✓ ' + t);
const peringatan = (t) => { console.log('  ! ' + t); masalah++; };
let masalah = 0;

if (!buf.subarray(0, 8).equals(SIG)) {
  console.error(`✗ ${berkas} BUKAN file PNG yang valid.` + (buf[0] === 0xff && buf[1] === 0xd8 ? ' (Isinya JPEG yang hanya diganti ekstensinya. Ekspor ulang sebagai PNG.)' : ''));
  process.exit(1);
}

// --- baca chunk ---
let pos = 8; let ihdr = null; const idat = []; let plte = null; let trns = null;
while (pos < buf.length) {
  const len = buf.readUInt32BE(pos); const tipe = buf.toString('ascii', pos + 4, pos + 8);
  const data = buf.subarray(pos + 8, pos + 8 + len);
  if (tipe === 'IHDR') ihdr = { w: data.readUInt32BE(0), h: data.readUInt32BE(4), bd: data[8], ct: data[9], interlace: data[12] };
  else if (tipe === 'IDAT') idat.push(data);
  else if (tipe === 'PLTE') plte = data;
  else if (tipe === 'tRNS') trns = data;
  else if (tipe === 'IEND') break;
  pos += 12 + len;
}
if (!ihdr) { console.error('✗ PNG rusak (IHDR tidak ada).'); process.exit(1); }
const { w, h, bd, ct, interlace } = ihdr;
const adaAlphaKanal = ct === 4 || ct === 6 || (ct === 3 && trns);

console.log(`${berkas}\n  ukuran ${w} x ${h} px, ${bd}-bit, ${['abu-abu', '', 'RGB', 'palet', 'abu-abu+alpha', '', 'RGBA'][ct]}, ${(buf.length / 1024).toFixed(0)} KB`);

// --- pemeriksaan dasar ---
if (w !== h) peringatan(`Gambar tidak persegi (${w}x${h}). Ikon akan gepeng/terpotong. Buat kanvas persegi.`); else ok('persegi');
if (w < 512) peringatan(`Resolusi rendah (${w}px). Ikon bisa tampak buram. Disarankan 1024x1024.`);
else if (w < 1024) ok(`resolusi ${w}px cukup (disarankan 1024px)`); else ok(`resolusi ${w}px`);

// --- analisis piksel (hanya untuk mode --foreground, atau bila ingin tahu transparansi) ---
function dekode() {
  if (interlace) return null;
  if (bd !== 8) return null;
  const kanal = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[ct];
  if (!kanal) return null;
  const raw = zlib.inflateSync(Buffer.concat(idat));
  const stride = w * kanal; const out = Buffer.alloc(h * stride);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)]; const baris = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1));
    for (let x = 0; x < stride; x++) {
      const a = x >= kanal ? out[y * stride + x - kanal] : 0;
      const b = y > 0 ? out[(y - 1) * stride + x] : 0;
      const c = x >= kanal && y > 0 ? out[(y - 1) * stride + x - kanal] : 0;
      let v = baris[x];
      if (f === 1) v += a; else if (f === 2) v += b; else if (f === 3) v += (a + b) >> 1;
      else if (f === 4) { const p = a + b - c; const pa = Math.abs(p - a); const pb = Math.abs(p - b); const pc = Math.abs(p - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
      out[y * stride + x] = v & 255;
    }
  }
  return { out, kanal };
}

const px = dekode();
if (!px) {
  console.log('  - (isi piksel tidak dianalisis: PNG berformat interlaced / bukan 8-bit; ukuran saja yang diperiksa)');
} else {
  const alphaDi = (i) => {
    if (ct === 6) return px.out[i * 4 + 3];
    if (ct === 4) return px.out[i * 2 + 1];
    if (ct === 3) { const idx = px.out[i]; return trns && idx < trns.length ? trns[idx] : 255; }
    return 255;
  };
  let transparan = 0; let luarAman = 0; let terisi = 0;
  let minX = w; let minY = h; let maxX = -1; let maxY = -1;
  const R = 0.5 * (66 / 108) * w; const cx = (w - 1) / 2; const cy = (h - 1) / 2;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const a = alphaDi(y * w + x);
    if (a < 16) { transparan++; continue; }
    terisi++;
    if (x < minX) minX = x; if (x > maxX) maxX = x; if (y < minY) minY = y; if (y > maxY) maxY = y;
    if (Math.hypot(x - cx, y - cy) > R) luarAman++;
  }
  const total = w * h;
  console.log(`  transparan ${(100 * transparan / total).toFixed(0)}% | isi menempati ${terisi ? Math.round(100 * (maxX - minX + 1) / w) : 0}% lebar x ${terisi ? Math.round(100 * (maxY - minY + 1) / h) : 0}% tinggi`);
  if (FOREGROUND) {
    if (!adaAlphaKanal || transparan / total < 0.02) peringatan('Lapisan depan hampir tidak punya area transparan. Untuk adaptive icon, gunakan PNG transparan berisi logo saja (latar diatur terpisah lewat warna).');
    else ok('memiliki area transparan');
    const persen = terisi ? 100 * luarAman / terisi : 0;
    if (persen > 0.5) peringatan(`${persen.toFixed(1)}% isi berada DI LUAR zona aman. Bagian itu bisa terpotong oleh bentuk bulat. Kecilkan logo hingga muat di lingkaran tengah (±61% lebar kanvas).`);
    else ok('seluruh isi berada di dalam zona aman (tidak akan terpotong)');
  } else if (adaAlphaKanal && transparan / total > 0.02) {
    ok('memiliki bagian transparan (pada launcher lama latarnya akan hitam/ikut tema; pertimbangkan latar solid untuk ikon utama)');
  }
}
console.log(masalah ? `\n${masalah} hal perlu diperhatikan.` : '\nSiap dipakai.');
process.exit(0);
