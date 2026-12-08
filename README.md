# FinFlow Flutter (`Flutter_KodeCatatanKeuangan`)

Aplikasi klien **FinFlow** berbasis Flutter untuk mencatat dan memantau keuangan pribadi secara terintegrasi dengan layanan backend (`Backend_CatatanKeuangan`).

## Fitur Utama (5 Use Case)
1. **Autentikasi Pengguna:** login dan registrasi akun untuk mengakses data keuangan pribadi.
2. **Pencatatan & Manajemen Transaksi:** menambah, mengubah, menghapus, dan meninjau riwayat pemasukan maupun pengeluaran (termasuk dukungan preset).
3. **Target Keuangan & Batas Pengeluaran:** mengatur target tabungan/keuangan dan limit pengeluaran harian.
4. **Laporan Keuangan:** melihat ringkasan dan rekapitulasi kondisi keuangan berdasarkan periode.
5. **Profil & Log Aktivitas:** mengelola informasi profil pengguna serta meninjau riwayat aktivitas.

## Screenshot
> Tambahkan tangkapan layar aplikasi di folder `screenshots/` (atau lampirkan di dokumentasi) dan tautkan di sini:
> - `![Beranda & Saldo](screenshots/home.png)`
> - `![Catatan Transaksi](screenshots/transaksi.png)`
> - `![Target & Laporan](screenshots/laporan.png)`

## Prasyarat
- **Flutter SDK** (pastikan `flutter doctor` berjalan tanpa kendala)
- Backend `Backend_CatatanKeuangan` aktif dan dapat diakses dari perangkat/emulator/browser tujuan

## Cara Menjalankan

### Web (Chrome)
```bash
flutter run -d chrome