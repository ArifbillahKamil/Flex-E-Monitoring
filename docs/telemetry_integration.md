# Integrasi telemetri Flex-E (M-05)

ESP32 menjalankan firmware di kendaraan. Sensor PZEM-017 mengukur energi DC. MAX485 menjembatani komunikasi RS485 antara sensor dan ESP32, lalu ESP32 mengirim pembacaan lewat Wi-Fi. Flutter membaca pembacaan dari Firebase Realtime Database. Koordinat kendaraan berasal dari GNSS ponsel teknisi. [Daftar komponen Flex-E](https://docs.google.com/spreadsheets/d/1JeyGqFZ4FI6kXpouNMeIIXNLnH966m39VsXV0bxj1wc/edit?gid=706281659#gid=706281659)

## Apa yang sudah bisa dicoba

Aplikasi dan simulator memakai Firebase Realtime Database Emulator di komputer lokal. Flutter membaca node tiap kendaraan, memvalidasi angka dan ID, serta mempertahankan sampel valid terakhir saat ada data cacat atau usang. Tampilan memakai nilai daya langsung dari payload. Saat counter turun di bawah kondisi penuh, pembacaan mentah tetap tampil dan estimasi ditahan sampai siklus yang bisa digunakan. Login, kendaraan, sesi, lokasi, serta ringkasan riwayat dalam mode ini memakai data demo.

1. Dari folder proyek, jalankan Firebase CLI dan biarkan terminalnya terbuka. Gunakan Java yang didukung oleh Firebase CLI. [Panduan Firebase Emulator](https://firebase.google.com/docs/emulator-suite/install_and_configure)

   ```powershell
   firebase emulators:start --only database --project demo-flexe-telemetry --config firebase.telemetry-emulator.json
   ```

2. Nyalakan emulator Android dan lihat ID-nya dengan `flutter devices`. Pada terminal lain, jalankan aplikasi dengan ID yang sesuai.

   ```powershell
   flutter run -d emulator-5554 --dart-define=TELEMETRY_EMULATOR=true
   ```

3. Masuk sebagai Operator pada layar login demo. Buka Detail kendaraan Flex-E 01, lalu jalankan simulator dari terminal komputer.

   ```powershell
   node tool/simulate_telemetry.mjs 20 flexe-01 5
   node tool/simulate_telemetry.mjs 40 flexe-02 5
   node tool/check_telemetry_emulator.mjs
   ```

   Enam pembacaan tiap kecepatan berasal dari lembar [Data Pengujian Konsumsi (Discharge)](https://docs.google.com/spreadsheets/d/1JeyGqFZ4FI6kXpouNMeIIXNLnH966m39VsXV0bxj1wc/edit?gid=0#gid=0). Nilai MPPT nol adalah data uji sintetis. Interval 5 detik mempercepat pemutaran ulang dan tidak mewakili durasi pengukuran aslinya. Setelah pengiriman berhenti, alat ditandai offline jika sampel valid terakhir diterima lebih dari 30 detik yang lalu. Untuk mengulang dari kondisi bersih, hentikan dan jalankan kembali Firebase Emulator.

Mode emulator diaktifkan lewat flag debug di Android. Konfigurasi terpisah mengikat database ke loopback komputer dan membuka baca hanya untuk `latest` dan `readings` per ID demo. Simulator memakai akses admin khusus emulator untuk menyuntikkan data. Gunakan konfigurasi khusus ini untuk emulator lokal saja. [Dokumentasi Realtime Database Emulator](https://firebase.google.com/docs/emulator-suite/connect_rtdb)

## Kesepakatan dan kontrak dengan Elektro

Rencana pemasangan kendaraan memakai dua PZEM-017. Sensor panel berada sebelum MPPT. Elektro mengonfirmasi bahwa sensor pada sisi kendaraan akan mengukur arus dan energi keluar dari baterai traksi, dan `energi` adalah counter Wh kumulatif sejak reset terakhir. Elektro juga mengonfirmasi bahwa 13,5 V berasal dari baterai portabel dan kedua sensor pada uji awal terpasang terbalik.

### Format firmware dua sensor

Elektro memberikan contoh payload untuk `/solar/live` pada `https://monitoring-panel-dc5ba-default-rtdb.asia-southeast1.firebasedatabase.app`.

```json
{
  "panel": {
    "ok": true,
    "tegangan": 18.52,
    "arus": 2.35,
    "daya": 43.5,
    "energi": 120
  },
  "baterai": {
    "ok": true,
    "tegangan": 76.40,
    "arus": 1.80,
    "daya": 137.5,
    "energi": 85
  },
  "timestamp": 1796718360000
}
```

Parser `SolarLiveSample` membaca kedua sensor secara terpisah dalam V, A, W, dan Wh serta membaca `timestamp` sebagai epoch milidetik. Sensor dengan `ok: false` ditandai tidak tersedia. Snapshot terbaru yang diperiksa sudah memuat kedua kanal bersama field lama `v`, `i`, `p`, `e`, dan `ts`. Gunakan objek `panel`, `baterai`, dan `timestamp` untuk uji dua kanal. Catatan alarm dan `rssi` masih berupa metadata.

| Field pada snapshot uji sebelum pemasangan dikoreksi | Tegangan | Arus | Daya | Energi |
| --- | ---: | ---: | ---: | ---: |
| `panel` | 84,02 V | 1,94 A | 162,9 W | 41 Wh |
| `baterai` | 13,49 V | 2,81 A | 37,9 W | 14 Wh |

Pemeriksaan ulang masih mengembalikan snapshot dengan `timestamp` yang sama (`1798196988402`). Untuk uji live, ambil beberapa snapshot berurutan setelah pemasangan dikoreksi dan ESP32 menyala. Cocokkan setiap kanal dengan titik ukur fisiknya, periksa bahwa `timestamp` bertambah, dan amati perubahan counter Wh saat ada beban. Angka uji awal dapat dipakai untuk menguji pembacaan format. Perhitungan persentase, jangkauan, dan peringatan kritis perlu data kendaraan yang tervalidasi serta keputusan tentang cara memperhitungkan kontribusi panel sebelum MPPT. Dashboard saat ini masih memakai simulasi lokal atau kontrak SDD pada emulator RTDB.

`/solar/live` memuat satu snapshot terbaru tanpa ID kendaraan. Untuk uji satu kendaraan, sepakati kendaraan yang terhubung ke path tersebut. Untuk beberapa kendaraan, gunakan path per perangkat agar tiap snapshot tersimpan terpisah. Nilai energi `panel` adalah pengukuran sebelum MPPT. Gunakan untuk tampilan panel dan pisahkan dari `mppt.wh` yang mengacu pada energi setelah MPPT. Perubahan metode estimasi baterai memerlukan keputusan tersendiri.

### Uji dua kanal di aplikasi

1. Jalankan Flex-E seperti biasa di Android atau iOS dengan `flutter run`, masuk sebagai **Operator**, lalu buka **Armada → Uji sensor Elektro**. Halaman membaca `/solar/live.json` lewat HTTPS sekitar tiap 5 detik selama layar terbuka.
2. Cocokkan tegangan, arus, daya, dan Wh kedua kanal dengan tampilan Elektro, lalu periksa waktu data. Jika umur data melewati 30 detik, pembacaan terakhir diberi label usang. Kanal yang melaporkan `ok: false` ditampilkan sebagai **Sensor tidak tersedia**.
3. Buka **Riwayat → Riwayat sensor Elektro** untuk melihat enam sampel Firebase yang direkam saat uji tanpa beban pada 29 Desember 2026. Pembacaan segar berikutnya, saat layar sensor terbuka, disimpan di perangkat dengan batas 50 sampel. Duplikat dan snapshot usang tidak ditambahkan.

Mode ini menggunakan izin baca yang berlaku pada node Elektro. Jika Firebase menolak akses, aplikasi menampilkan pesan penolakan. Pengujian ini hanya menampilkan pembacaan mentah dan belum mengaitkan snapshot ke kendaraan atau perhitungan baterai dan jangkauan.

### Kontrak armada menurut SDD

| Aspek | Sketch satu sensor yang dikirim | Kontrak Flex-E menurut SDD M-05 dan §5.2 |
| --- | --- | --- |
| Pengukuran | Firmware `pzem017_wifi.ino` membaca satu PZEM. `index.html` menampilkan pembacaan live tersebut sebagai sisi panel. | Dua pembacaan terpisah, baterai traksi dan keluaran MPPT. |
| Path | `/solar/live`, satu snapshot ditimpa tiap 5 detik. | `devices/{deviceId}/latest` dan `devices/{deviceId}/readings/{ts}`. |
| Isi | `v`, `i`, `p`, `e`, `alarm`, `ts`. | `device_id`, `ts`, `received_at`, `battery` dan `mppt`. |
| Waktu | `ts` diisi oleh server dalam milidetik. | `ts` adalah waktu pengukuran dalam detik. `received_at` adalah waktu server dalam milidetik. |

Contoh payload setelah timestamp Firebase diselesaikan oleh server.

```json
{
  "device_id": "flexe-01",
  "ts": 1760947200,
  "received_at": 1760947201234,
  "battery": { "v": 78.4, "a": 12.3, "p_out": 964.3, "wh": 421.5 },
  "mppt": { "v": 14.1, "a": 2.1, "p_in": 29.6, "wh": 8.2 }
}
```

Akses perangkat produksi perlu dibatasi per ID perangkat dan menggunakan HTTPS dengan verifikasi sertifikat. Simpan kredensial Wi-Fi di konfigurasi lokal firmware.
