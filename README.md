# FinFlow

Aplikasi **pencatat keuangan pribadi** berbasis Flutter: catat pemasukan dan pengeluaran, pantau saldo, lihat grafik per kategori, tetapkan target tabungan, dan atur limit pengeluaran harian.

[![Flutter CI](https://github.com/Disroverity/Flutter_KodeCatatanKeuangan/actions/workflows/ci.yml/badge.svg)](https://github.com/Disroverity/Flutter_KodeCatatanKeuangan/actions/workflows/ci.yml)

> Aplikasi ini membutuhkan backend: [Backend_CatatanKeuangan](https://github.com/Disroverity/Backend_CatatanKeuangan) (Node.js + MySQL). Jalankan backend terlebih dahulu.

<!-- Tambahkan tangkapan layar di docs/screenshots/ lalu tautkan di sini, mis.: ![Beranda](docs/screenshots/beranda.png) -->

## Daftar isi

- [Fitur](#fitur)
- [Arsitektur](#arsitektur)
- [Prasyarat](#prasyarat)
- [Menjalankan aplikasi](#menjalankan-aplikasi)
- [Build rilis (APK bertanda tangan)](#build-rilis-apk-bertanda-tangan)
- [Pengujian](#pengujian)
- [Known Limitations](#known-limitations)
- [Troubleshooting](#troubleshooting)

## Fitur

| Tab | Kemampuan |
|---|---|
| **Beranda** | Ringkasan saldo, pemasukan, dan pengeluaran; saldo dapat disembunyikan; peringatan limit harian |
| **Catatan** | Tambah, ubah (termasuk ganti jenis pemasukan/pengeluaran), dan hapus transaksi; 8 kategori pengeluaran; preset (maksimal 10) dan input cepat |
| **Grafik** | Ringkasan per periode (hari ini, minggu ini, bulan ini); diagram donat per kategori pengeluaran; halaman Detail Grafik dengan **rentang tanggal sendiri** serta **ekspor PDF dan CSV** |
| **Target** | Target tabungan/penghasilan dengan progres dan saran alokasi harian; limit pengeluaran harian dengan ambang peringatan |
| **Profil** | Ubah profil dan avatar, ganti password, pengaturan notifikasi, riwayat aktivitas, keluar akun |

Halaman login/daftar memiliki tombol mata untuk melihat password yang diketik.

## Arsitektur

Aplikasi memakai pola berlapis **View → Controller → ApiClient → Backend**. View tidak pernah memanggil jaringan secara langsung.

```mermaid
flowchart TB
    V["views/<br/>halaman & widget (UI)"] --> C["controllers/<br/>validasi input & aturan tampilan"]
    C --> M["models/<br/>User, TargetKeuangan,<br/>CatatanKeuangan"]
    C --> A["utils/api_client.dart<br/>token, timeout, penanganan error"]
    A -->|"HTTP + JSON, Bearer token"| B[("Backend API")]
    V --> U["utils/formatters.dart<br/>rupiah, tanggal, CSV"]
    V --> S["utils/session_manager.dart<br/>sesi & token"]
    S --> A
```

### Struktur folder

```
lib/
├── main.dart                     # titik masuk; memilih layar awal berdasarkan sesi
├── config/
│   ├── api_config.dart           # alamat API (diatur lewat --dart-define)
│   └── app_colors.dart           # palet warna
├── models/                       # User, TargetKeuangan, CatatanKeuangan, ...
├── controllers/                  # Auth, Catatan, Target, Profil, Laporan (PDF/CSV)
├── utils/
│   ├── api_client.dart           # satu-satunya pintu ke jaringan
│   ├── formatters.dart           # formatRupiah, formatTanggalApi, parseNominal, escapeCsv
│   └── session_manager.dart      # penyimpanan sesi (SharedPreferences)
└── views/
    ├── auth_page.dart            # login & daftar
    ├── home_page.dart            # kerangka 5 tab + Beranda
    ├── catatan/                  # daftar, form tambah, detail, edit transaksi, edit preset
    ├── informasi/                # grafik, detail grafik (ekspor), donut chart
    ├── target/                   # target, tambah, detail, limit harian, notifikasi limit
    └── profil/                   # profil, edit, ubah password, riwayat aktivitas, avatar
test/                             # tes unit & widget (lihat bagian Pengujian)
```

### Sesi dan autentikasi

```mermaid
sequenceDiagram
    participant U as Pengguna
    participant App as Aplikasi
    participant API as Backend

    U->>App: login (username, password)
    App->>API: POST /login
    API-->>App: user + token (JWT)
    App->>App: simpan sesi (maks. 7 hari)

    Note over App,API: Setiap permintaan berikutnya membawa<br/>Authorization: Bearer token

    App->>API: GET /transaksi
    API-->>App: 401 (token kedaluwarsa)
    App->>App: hapus sesi, kembali ke halaman login
```

### Keputusan desain

- **`ApiClient` tidak pernah melempar exception.** Server mati, timeout (15 detik), respons non-JSON, dan error lain diubah menjadi `{success:false, message}` dengan pesan yang ramah. UI cukup menampilkan `message`.
- **`401` = sesi habis.** `ApiClient` memicu logout otomatis satu kali (walau beberapa permintaan gagal bersamaan). Pengecualian: login/registrasi tidak memicunya, karena `401` di sana berarti password salah.
- **Identitas dari token.** Aplikasi tidak mengirim `userId` ke server; backend menentukannya dari token.
- **Satu format.** Semua tampilan uang memakai `formatRupiah` (`Rp 1.500.000`, negatif `-Rp 50.000`).

## Prasyarat

- Flutter SDK dengan Dart `^3.13.7` (lihat `pubspec.yaml`)
- Android Studio atau Android SDK (target yang diuji: **Android**)
- Backend FinFlow yang sedang berjalan

## Menjalankan aplikasi

```bash
git clone https://github.com/Disroverity/Flutter_KodeCatatanKeuangan.git
cd Flutter_KodeCatatanKeuangan
flutter pub get
```

Alamat backend **tidak di-hardcode**. Tentukan saat menjalankan dengan `--dart-define=API_BASE_URL=...`:

| Target | Perintah |
|---|---|
| Emulator Android | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api` |
| HP fisik (satu Wi-Fi dengan PC) | `flutter run --dart-define=API_BASE_URL=http://IP-LAN-PC:3000/api` |
| Produksi | `flutter build apk --release --dart-define=API_BASE_URL=https://domain-anda.com/api` |

Jika `API_BASE_URL` tidak diisi, bawaannya `http://localhost:3000/api`. Untuk HP fisik, cari IP komputer dengan `ipconfig` (Windows) lalu pastikan firewall mengizinkan port 3000.

## Build rilis (APK bertanda tangan)

`applicationId` aplikasi adalah `io.github.disroverity.finflow`. Build release ditandatangani dengan kunci Anda sendiri, yang dibaca dari `android/key.properties` (tidak pernah di-commit).

**1. Buat keystore di luar repo:**

```bash
keytool -genkeypair -v -keystore ~/finflow-keystore/finflow-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias finflow
```

**2. Salin `android/key.properties.example` menjadi `android/key.properties` lalu isi:**

```properties
storePassword=PASSWORD_ANDA
keyPassword=PASSWORD_ANDA
keyAlias=finflow
storeFile=C:/Users/NAMA_ANDA/finflow-keystore/finflow-release.jks
```

- Path memakai garis miring (`/`), juga di Windows.
- Tidak boleh ada spasi di akhir nilai.
- Keystore PKCS12 (bawaan `keytool`) hanya mendukung satu password: `storePassword` dan `keyPassword` harus sama.

**3. Build:**

```bash
flutter build apk --release --dart-define=API_BASE_URL=http://IP-LAN-PC:3000/api
```

APK ada di `build/app/outputs/flutter-apk/app-release.apk`. Bila `key.properties` tidak ada, build tetap berjalan tetapi memakai kunci **debug** dan menampilkan peringatan; jangan bagikan APK seperti itu.

> **Cadangkan keystore** di dua tempat terpisah dan simpan passwordnya dengan aman. Jika hilang, pembaruan aplikasi tidak dapat diterima oleh pengguna yang sudah memasang versi sebelumnya.

## Pengujian

```bash
flutter analyze          # analisis statis
flutter test             # semua tes
flutter test test/utils  # per folder
```

| Folder | Isi |
|---|---|
| `test/utils` | `formatters`, `ApiClient` (header token, timeout, 401, respons rusak), `SessionManager` |
| `test/models` | `User`, `TargetKeuangan` (termasuk pembagian dengan nol), `CatatanKeuangan` |
| `test/controllers` | Validasi input dan kontrak permintaan ke backend untuk Auth, Catatan, Target, Profil |
| `test/widget` | Halaman login (termasuk tombol mata) dan smoke test pemilihan layar awal |

Tes memakai server palsu (`test/helpers/server_palsu.dart`) sehingga **tidak membutuhkan backend maupun jaringan**. CI GitHub menjalankan `flutter analyze` dan `flutter test` pada setiap push dan pull request.

## Known Limitations

- **Hanya Android yang diuji.** Folder iOS, web, dan desktop berasal dari templat Flutter dan belum diverifikasi.
- **Wajib online.** Seluruh data diambil dari backend; belum ada mode offline atau cache lokal.
- **Tidak memakai HTTPS secara bawaan.** Alamat bawaan berupa HTTP, sehingga token dapat disadap pada jaringan yang tidak tepercaya. Untuk produksi, gunakan backend ber-HTTPS.
- **Token disimpan tanpa enkripsi** di `SharedPreferences`. Penyimpanan aman (mis. `flutter_secure_storage`) dapat menjadi penguatan berikutnya.
- **Sesi 7 hari tanpa refresh token.** Setelah itu pengguna harus login ulang.
- **Notifikasi limit hanya berupa peringatan di dalam aplikasi** (muncul saat aplikasi digunakan). Belum ada notifikasi push atau tugas latar belakang.
- **Ekspor CSV dibagikan lewat mekanisme berbagi paket `printing`** (bertipe PDF), sehingga sebagian aplikasi tujuan mungkin tidak mengenalinya sebagai CSV. Perbaikan penuh membutuhkan paket seperti `share_plus`.
- **Hanya Rupiah, tanpa desimal.** Input memperlakukan titik dan koma sebagai pemisah ribuan, dan tampilan memotong pecahan (tidak membulatkan).
- **Cakupan tes.** Logika (controller, model, `ApiClient`, sesi) dan halaman login sudah teruji; halaman setelah login (Beranda, Catatan, Grafik, Target, Profil) belum punya tes widget.
- **Catatan kualitas kode.** `flutter analyze` masih menampilkan beberapa info dan peringatan lama (mis. `use_build_context_synchronously`, field tidak terpakai). Model `Pemasukan`, `Pengeluaran`, dan `Preset` belum dipakai (sisa rancangan awal). Controller mengembalikan `Map` tanpa tipe kuat.

## Troubleshooting

| Gejala | Penyebab dan solusi |
|---|---|
| "Tidak dapat terhubung ke server." | Pastikan backend berjalan; `API_BASE_URL` benar (emulator: `10.0.2.2`, HP fisik: IP LAN PC); HP dan PC satu jaringan; firewall mengizinkan port 3000. Pada APK release, pastikan izin `INTERNET` ada di `android/app/src/main/AndroidManifest.xml`. |
| Selalu kembali ke halaman login | Token kedaluwarsa (7 hari) atau `JWT_SECRET` backend berubah. Login ulang. |
| Build Windows gagal: `this and base files have different roots` | Proyek dan Pub cache berada di drive berbeda (mis. `D:` dan `C:`). Tambahkan `kotlin.incremental=false` di `android/gradle.properties`, lalu `flutter clean` dan build ulang. Alternatif: pindahkan Pub cache ke drive yang sama (`setx PUB_CACHE "D:\PubCache"`). |
| Peringatan `key.properties tidak ditemukan` saat build | Build memakai kunci debug. Buat `android/key.properties` (lihat bagian build rilis). |
| `android/key.properties: ... spasi di awal/akhir` atau `file keystore tidak ditemukan` | Periksa spasi di akhir nilai, dan pakai `/` (bukan `\`) pada path. |

## Lisensi

Proyek pembelajaran. Lihat berkas `LICENSE`.
