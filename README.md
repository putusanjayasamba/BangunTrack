<p align="center">
  <img src="assets/icons/banguntrack_launcher.svg" width="96" alt="Logo BangunTrack" />
</p>

# BangunTrack (`progres_proyek_rab`)

Aplikasi Flutter untuk memantau proyek konstruksi, item pekerjaan Rencana Anggaran Biaya (RAB), progres fisik, realisasi biaya, dan dokumentasi foto pekerjaan secara lokal menggunakan SQLite.

## Identitas

| Item | Keterangan |
| :--- | :--- |
| **Nama** | Putu Sanjaya Samba |
| **NIM** | 2401020087 |
| **Kelas** | IF PAGI3 |
| **Mata kuliah** | Pemrograman Mobile (IF23P1903) ? UAS |
| **Judul aplikasi** | BangunTrack ? Aplikasi Tracking Progres Proyek & Realisasi Biaya RAB |
| **APK release** | `build/app/outputs/flutter-apk/app-release.apk` (54,6 MB) ? SHA-256 `8364F7417C28DD329BD5EBE915BF256A03C170BE662B031CE5A3A319D18DEA83` |

## Fitur

### Autentikasi lokal
- Registrasi akun (nama lengkap, email, kata sandi minimal 8 karakter, konfirmasi kata sandi), login, logout, dan pemulihan sesi otomatis.
- Kata sandi disimpan sebagai hash **PBKDF2** di database lokal (`lib/features/authentication/data/password_hasher.dart`).
- Validasi email, kata sandi, dan konfirmasi dengan pesan error yang jelas.

### Data proyek
- Tambah, lihat, ubah, dan hapus proyek beserta kode proyek, lokasi, tanggal mulai, dan deskripsi.
- Pilih proyek aktif yang menjadi konteks dashboard, item pekerjaan, dan realisasi biaya.

### Item pekerjaan & RAB
- CRUD item pekerjaan: nama, volume, satuan, dan harga satuan.
- Nilai item (`volume ? harga satuan`), total RAB, dan bobot pekerjaan (%) dihitung otomatis, tidak disimpan sebagai kolom terpisah.

### Update progres & dokumentasi foto (bonus)
- Update progres per item (`0?100%`) beserta catatan opsional dan riwayat perubahan (terbaru lebih dulu).
- Validasi rentang `0?100` dan larangan penurunan progres terhadap nilai sebelumnya.
- Dokumentasi foto per item pekerjaan: pilih dari galeri atau ambil lewat kamera (`image_picker`), tambahkan keterangan, lihat daftar foto tersimpan, dan hapus foto.

### Realisasi biaya & peringatan
- Catat transaksi realisasi biaya per item (nominal, tanggal, keterangan) dan tampilkan riwayat transaksi.
- Hitung total realisasi per item/proyek dan tampilkan banner peringatan bila realisasi melebihi `nilai item ? progres item`, lengkap dengan selisih kelebihannya.

### Tampilan & navigasi
- Navigasi berbasis `Navigator` dengan 6 rute bernama: login, register, dashboard, data proyek, item pekerjaan, dan realisasi biaya.
- Responsif: navigasi bawah pada layar ponsel dan sidebar pada layar lebar.
- Tampilan untuk data kosong, sedang memuat (`CircularProgressIndicator`), dan error (pesan spesifik + tombol coba lagi).

## Screenshot Aplikasi

Seluruh screenshot berikut diambil langsung dari aplikasi **BangunTrack** yang berjalan pada perangkat Android.

### A. Halaman Utama

| 1. Halaman Login | 2. Halaman Register |
| :---: | :---: |
| ![Halaman Login](screenshots/01-Login.jpeg) | ![Halaman Register](screenshots/02-Register.jpeg) |
| Form **Masuk ke BangunTrack** dengan input email, kata sandi (toggle *Lihat*), tombol **Masuk ke Dashboard**, dan tautan **Daftar sekarang**. | Form **Buat Workspace Anda** dengan input nama lengkap, email, kata sandi (minimal 8 karakter), konfirmasi kata sandi, dan tombol **Buat Akun**. |

| 3. Dashboard | 4. Daftar Proyek |
| :---: | :---: |
| ![Dashboard](screenshots/03-Dashboard.jpeg) | ![Daftar Proyek](<screenshots/04-Data Proyek.jpeg>) |
| Halaman **Ringkasan Proyek** menampilkan sapaan pengguna, kartu banner proyek aktif (`PRJ-001 · Pembangunan Ruang Kelas`, progres `65%`), dan KPI anggaran serta realisasi. | Halaman **Proyek** dengan tombol **+ Tambah Proyek**, ringkasan progres proyek aktif, dan kartu **Daftar Proyek** beserta penanda status aktif. |

| 5. Item Pekerjaan dan RAB | 6. Halaman Realisasi Biaya |
| :---: | :---: |
| ![Item Pekerjaan dan RAB](<screenshots/05-Item Pekerjaan & RAB.jpeg>) | ![Halaman Realisasi Biaya](<screenshots/06-Realisasi Biaya.jpeg>) |
| Halaman **Item Pekerjaan** dengan tombol **+ Tambah Item**, banner progres proyek aktif, dan daftar rincian pekerjaan RAB. | Halaman **Realisasi Biaya** menampilkan ringkasan **Total Realisasi Biaya** (`Rp68.000.000` dari `Rp100.000.000` / `68%`), banner proyek aktif, dan bagian **Catat Transaksi**. |

### B. Bukti Fitur Wajib

| 7. Tambah Proyek | 8. Tambah Item Pekerjaan |
| :---: | :---: |
| ![Tambah Proyek](<screenshots/07-Tambah Proyek.jpeg>) | ![Tambah Item Pekerjaan](<screenshots/08-Tambah Item Pekerjaan.jpeg>) |
| Dialog **Tambah Proyek Baru** berisi input nama proyek, kode proyek (`PRJ-002`), lokasi, pemilih tanggal mulai, dan deskripsi proyek. | Dialog **Tambah Item Pekerjaan** berisi input nama pekerjaan, volume, satuan, harga satuan (`Rp`), serta catatan perhitungan bobot otomatis. |

| 9. Edit Item Pekerjaan | 10. Update Progres Pekerjaan |
| :---: | :---: |
| ![Edit Item Pekerjaan](<screenshots/09-Edit Item Pekerjaan.jpeg>) | ![Update Progres Pekerjaan](<screenshots/10-Update Progres.jpeg>) |
| Dialog **Edit Item Pekerjaan** (`pondasi`) untuk mengubah nama, volume, satuan, dan harga satuan dengan pembaruan bobot otomatis. | Dialog **Update Progres — pondasi** berisi input persentase progres (`100%`), realisasi biaya (`Rp50.000.000`), dan catatan opsional. |

| 11. Hapus Item Pekerjaan | 12. Catat Transaksi Biaya |
| :---: | :---: |
| ![Hapus Item Pekerjaan](<screenshots/12-Hapus Item.jpeg>) | ![Catat Transaksi Biaya](<screenshots/13-Catat Transaksi.jpeg>) |
| Dialog konfirmasi **Hapus Item Pekerjaan** sebelum menghapus item (`pondasi`) dari daftar RAB. | Formulir **Catat Transaksi** dengan pilihan dropdown item pekerjaan, tanggal transaksi, keterangan, dan **Riwayat Transaksi** (`Total: Rp68.000.000`). |

| 13. Peringatan Realisasi Biaya Melebihi Batas | 14. Validasi Progres Tidak Boleh Menurun |
| :---: | :---: |
| ![Peringatan Realisasi Biaya Melebihi Batas](<screenshots/14-Peringatan Realisasi biaya Melebihi Progres.jpeg>) | ![Validasi Progres Tidak Boleh Menurun](screenshots/15-progres-menurun-ditolak.jpeg) |
| Kartu **Peringatan Biaya** (`1 Item`) dan banner **Perhatian: Realisasi biaya melampaui progres** pada `Pekerjaan Dinding` (kelebihan `Rp3.000.000` dari batas `50% × Rp30.000.000`). | Notifikasi error `Progres tidak dapat diturunkan dari 100 menjadi 90.` saat mencoba menurunkan progres item `pondasi`. |

| 15. Logout | 16. Daftar Item Pekerjaan |
| :---: | :---: |
| ![Logout](screenshots/16-Logout.jpeg) | ![Daftar Item Pekerjaan](<screenshots/17-daftar item pekerjaan.jpeg>) |
| Menu popover **Akun Terdaftar** (`Made Manuwijaya`, `made@gmail.com`) dengan tombol **Keluar** untuk keluar dari sesi pengguna. | Daftar kartu **Item Pekerjaan RAB** lengkap dengan volume, harga satuan, nilai RAB, realisasi, serta **Bobot Pekerjaan** (`50%` pada `pondasi` dan `30%` pada `Pekerjaan Dinding`). |

### C. Fitur Bonus

| Dokumentasi Foto per Item Pekerjaan | Keterangan |
| :---: | :--- |
| ![Dokumentasi Foto per Item Pekerjaan](<screenshots/11-Dokumentasi Foto.jpeg>) | Dialog **Dokumentasi · pondasi** sebagai fitur bonus untuk memilih foto dari galeri atau mengambil foto kamera, menambahkan keterangan opsional, melihat daftar foto tersimpan beserta status unggah, dan menghapus dokumentasi foto per item pekerjaan. |

## Cara Menjalankan

Prasyarat: Flutter SDK (channel stable, Dart 3) dan Android SDK/perangkat atau emulator.

```bash
flutter pub get
flutter run
```

Build APK release Android:

```bash
flutter build apk --release
# hasil: build/app/outputs/flutter-apk/app-release.apk
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Analisis & pengujian:

```bash
flutter analyze
flutter test
```

## Struktur Kode

```text
lib/
  main.dart                     titik masuk aplikasi
  app/
    app.dart                    MaterialApp, tema, ChangeNotifierProvider, AuthGate
    routes.dart                 rute terpusat (Navigator) + WorkspaceRouteArgs
    theme/app_theme.dart        palet warna & tema BangunTrack
  core/
    constants/app_constants.dart
    services/                   LocalDatabaseService + factory SQLite per platform
    utils/                      input_validators.dart, currency_formatter.dart
    widgets/
  models/
    auth_models.dart            AuthUserInfo, AuthActionResult, AuthFailure
    dashboard_models.dart       ProjectSummary, RabWorkItem, CostTransactionEntry,
                                WorkItemPhotoEntry, ProgressHistoryEntry, DashboardSnapshot
    models.dart                 barrel export
  features/
    authentication/             data/ (repository, password hasher) & presentation/ (login, register, AuthController)
    dashboard/                  data/ (rab_calculations, dashboard_repository) & presentation/ (DashboardPage, DashboardController, widgets)
    projects/                   data/ (project repository) & presentation/ (ProjectsPage, form, kartu)
    work_items/                 domain/ (progress_rules.dart), data/ (item, progres, foto, image picker), presentation/ (WorkItemsPage, dialog)
    cost_realization/           domain/ (cost_rules.dart), data/ (cost repository), presentation/ (CostRealizationPage, form, riwayat)
assets/icons/
  banguntrack_launcher.svg      sumber vektor ikon aplikasi (logo + latar putih)
screenshots/                    17 screenshot aplikasi Android
tools/
  generate_launcher_icons.py    generator ikon launcher seluruh platform dari geometri logo
test/                           15 berkas unit test & widget test (124 pengujian)
android/ ios/ web/ macos/ windows/   konfigurasi & ikon launcher tiap platform
```

Pemetaan folder terhadap kebutuhan UAS: `models` ? `lib/models/`; `services/logic` ? `lib/core/services/` + `lib/features/*/data/` + `lib/features/*/domain/`; `screens` ? `lib/features/*/presentation/pages/`; `widgets` ? `lib/features/*/presentation/widgets/`.

## Rumus Perhitungan

Aturan bisnis inti diimplementasikan sebagai fungsi/kelas Dart murni (tanpa widget):

- **Nilai item** = `volume ? harga satuan` (`RabWorkItem.rabValue`, `lib/models/dashboard_models.dart`).
- **Total RAB** = `? nilai semua item` (`withComputedWeights`, `lib/features/dashboard/data/rab_calculations.dart`).
- **Bobot item (%)** = `(nilai item / total RAB) ? 100` (`withComputedWeights`).
- **Progres proyek (%)** = `? (bobot item ? progres item) / 100` (`metricsFromItems`).
- **Batas realisasi wajar** = `(progres item / 100) ? nilai item` (`CostRules.progressBudgetLimit`, `lib/features/cost_realization/domain/cost_rules.dart`).
- **Peringatan biaya** muncul bila `realisasi > batas realisasi wajar` (`CostRules.isOverBudget`); kelebihan = `realisasi ? batas realisasi wajar`.
- **Validasi progres**: nilai harus `0?100` dan tidak boleh turun dari progres sebelumnya (`ProgressRules`, `lib/features/work_items/domain/progress_rules.dart`).

Contoh uji (sesuai halaman UAS): Pondasi `50 m3 ? Rp1.000.000`, Dinding `200 m2 ? Rp150.000`, Atap `100 m2 ? Rp200.000` ? total RAB `Rp100.000.000` (bobot 50/30/20). Progres 100/50/0% ? progres proyek `65%`. Dinding progres 50% dengan realisasi `Rp18.000.000` ? peringatan (batas `Rp15.000.000`, kelebihan `Rp3.000.000`). Progres Dinding `50% ? 40%` ditolak.

## Pengujian

```bash
flutter test
# 00:59 +124: All tests passed!
```

Total **124 pengujian lulus** (unit test model/aturan bisnis/repository + widget test alur):

- `test/rab_calculations_test.dart` ? bobot dari `volume ? harga satuan`, total RAB `Rp100.000.000`, progres proyek `65%`.
- `test/progress_rules_test.dart` ? rentang `0?100`, tolak penurunan progres (termasuk `50% ? 40%`).
- `test/cost_rules_test.dart` ? batas `(progress/100) ? nilai item`, peringatan realisasi `Rp18.000.000` melebihi batas `Rp15.000.000`.
- `test/model_serialization_test.dart` ? `fromMap`/`toMap` seluruh model utama.
- `test/local_*_repository_test.dart`, `test/dashboard_repository_test.dart` ? CRUD, aturan bisnis di level repository, persistensi SQLite.
- `test/widget_test.dart`, `test/local_*_flow_test.dart`, `test/responsive_layout_test.dart` ? form, validasi, navigasi, tampilan kosong/memuat/error, responsif 360?390 px.

## Mengubah Aturan

Aturan bisnis dipusatkan agar mudah diubah saat demo/tanya jawab:

- Ubah rumus/batas biaya di `lib/features/cost_realization/domain/cost_rules.dart` (mis. ubah `progressBudgetLimit` atau kondisi `isOverBudget`).
- Ubah aturan rentang/penurunan progres di `lib/features/work_items/domain/progress_rules.dart`.
- Ubah rumus nilai/bobot/progres proyek di `lib/features/dashboard/data/rab_calculations.dart` dan `lib/models/dashboard_models.dart`.
- Setelah mengubah aturan, jalankan ulang: `flutter test` (dan sesuaikan test yang memang terkait aturan yang diubah).

## Asumsi

- Satu perangkat dipakai untuk akun lokal; data disimpan di SQLite `banguntrack.db` pada perangkat (tanpa backend/sinkronisasi cloud).
- Bobot item dihitung otomatis dari nilai RAB (`volume ? harga satuan`) dan tidak diinput manual agar konsisten.
- Progres proyek dihitung dari bobot item ? progres item; item dengan total RAB nol menghasilkan progres 0.
- Batas realisasi wajar mengikuti progres item (`nilai item ? progres item`); realisasi di atas batas memunculkan peringatan, bukan pemblokiran mutlak, agar pencatatan lapangan tetap bisa disimpan.
- Foto dokumentasi disimpan sebagai berkas lokal pada perangkat (path disimpan di database).
- Build release memakai debug signing key bawaan template Flutter (cukup untuk kebutuhan UAS).

## Pengembangan Berikutnya

- Ekspor laporan proyek/RAB/realisasi ke PDF atau Excel.
- Sinkronisasi data ke server/cloud dan multi-perangkat.
- Peran pengguna (owner/mandor/admin) dengan hak akses berbeda.
- Notifikasi pengingat saat progres stagnan atau realisasi mendekati/melebihi batas.
- Grafik tren progres dan biaya per periode.
- Backup/restore database lokal.
