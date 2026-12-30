# Flex-E Monitor

Prototipe mobile internal untuk pemantauan kendaraan listrik teknisi bengkel panggilan. Dibangun dengan Flutter, Riverpod 3.x manual, go_router, dan flutter_map/OpenStreetMap.

## Menjalankan

Gunakan Flutter 3.35.4 / Dart 3.9.2 atau versi kompatibel. Android minimal API 26, iOS minimal 13.0. Pilih perangkat Android/iOS sebelum menjalankan aplikasi.

```sh
flutter pub get
flutter devices
flutter run -d <device-id>
```

Tile OpenStreetMap dan pembacaan sensor Elektro membutuhkan internet. Penanda posisi tetap tersedia saat tile gagal dimuat. Login, sesi, dan riwayat lokal dapat digunakan tanpa konfigurasi Firebase Flex-E.

Untuk mencoba aliran telemetri perangkat tanpa ESP32, ikuti [panduan Firebase Emulator dan simulator](docs/telemetry_integration.md). Mode ini memakai emulator Android dan punya opsi terpisah dari peluncuran demo biasa.

## Akun demo

| Role | Email | Kata sandi demo |
|---|---|---|
| Teknisi | teknisi@flexe.demo | flexe123 |
| Operator | operator@flexe.demo | flexe123 |

Pilihan role di login mengisi kredensial contoh. Repository menentukan role dari akun yang cocok dengan email. Kredensial di atas adalah data contoh publik untuk prototipe.

## Mencoba alur

1. Masuk sebagai teknisi, pilih kendaraan tersedia, setujui simulasi lokasi, lalu mulai sesi.
2. Pantau baterai, estimasi jangkauan, telemetri baterai dan MPPT. Gulir ke kontrol simulasi untuk menambah perjalanan 1 km atau memilih Normal, Kritis, dan Offline.
3. Skenario Kritis memicu peringatan dalam aplikasi saat transisi status. Pengulangan pembaruan kritis tidak menggandakan peringatan. Skenario Normal memulihkan data demo. Offline mempertahankan data terakhir dengan penanda usang.
4. Akhiri sesi dengan konfirmasi untuk menyimpan ringkasan perjalanan. Periksa halaman Riwayat dan detailnya.
5. Keluar, lalu masuk sebagai operator. Coba pencarian dan filter armada, detail unit, peta dengan marker yang dapat dipilih, serta pratinjau pengelolaan melalui halaman Akun.
6. Flex-E 03 memiliki contoh sesi yatim dengan lokasi lebih lama dari 60 menit. Operator dapat melepasnya dengan konfirmasi pada detail unit.

Pada Android dan iOS, sesi login, kendaraan dalam simulasi, sesi aktif, dan perjalanan yang selesai tersimpan di perangkat. Menutup aplikasi akan mempertahankan sesi. Keluar lewat menu Akun mengakhiri sesi dan menghapus status login, sementara riwayat tetap tersedia. Data lokal hanya berlaku untuk instalasi yang sama dan dapat hilang jika aplikasi dihapus atau penyimpanannya dibersihkan.

Pada akun Operator, buka **Armada → Uji sensor Elektro** untuk membaca Firebase Elektro langsung. Menu **Riwayat → Riwayat sensor Elektro** memuat enam sampel uji tanpa beban pada 29 Desember 2026 dan hingga 50 pembacaan baru yang tersimpan saat layar sensor dibuka.

## Cakupan prototipe

Sudah tersedia landing, login dua role, pembatas rute, sesi/pemilihan kendaraan, perhitungan persentase energi Wh, estimasi sederhana, status kritis dengan histeresis, notifikasi dalam aplikasi, dashboard/filter armada, detail energi, peta, riwayat/detail perjalanan, akun, dan pelepasan sesi yatim.

Pengelolaan akun/kendaraan/konfigurasi berupa pratinjau baca saja. Autentikasi Firebase, sinkronisasi lintas perangkat, transaksi klaim lintas perangkat, GNSS dan izin OS/background, push FCM, ekspor CSV, perekaman jejak perjalanan nyata, koreksi drift baterai, dan training/inferensi model masih merupakan tahap integrasi. Prototipe menampilkan estimasi sederhana berdasarkan fallback 36,5 Wh/km. Perjalanan dari kontrol simulasi dicatat sebagai simulasi.

Kontrak Firebase dan payload perangkat mengikuti AGENTS.md serta SDD bagian 5. Keputusan pengguna tanggal 9 November 2026 menetapkan scope internal dua role sesuai AGENTS.md dan SDD. Tampilan mengambil inspirasi gradasi lavender/biru/mint, kartu putih, dan navigasi bawah pada SDD halaman 33–34. Perbedaan SRS bagian 2.2–2.3 dicatat di AGENTS.md.

## Struktur

`lib/core` berisi tema dan router. `lib/features` memisahkan auth, fleet, session, battery, notification, map, history, dan management. Entity serta interface repository berada di domain Dart murni. Repository demo berada di data dan disediakan melalui provider yang dapat di-override. Controller Riverpod mengatur state serta alur, sedangkan presentation berisi layar dan widget. Komponen visual dan snapshot lintas fitur berada di `lib/shared`.

## Verifikasi

```sh
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter test test/prototype_widget_test.dart --dart-define=CAPTURE_PROTOTYPE=true
flutter build apk --debug
```

Perintah capture opsional menghasilkan PNG tampilan mobile di `build/prototype/`. Widget test memakai ukuran 390 × 844 dan menonaktifkan unduhan tile melalui override provider. Unit test mencakup perhitungan energi, histeresis, role guard, dan autentikasi demo. Controller test memakai ProviderContainer, override repository dengan mocktail, dan waktu deterministik untuk memverifikasi sesi, riwayat, serta transisi notifikasi.

GitHub Actions menjalankan format, analyze, dan test pada pull request serta push ke main.
