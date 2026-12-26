<p align="center">
  <img src="assets/icons/banguntrack_launcher.svg" width="96" alt="Logo BangunTrack" />
</p>

# BangunTrack (`progres_proyek_rab`)

## Identitas

| Item | Keterangan |
| :--- | :--- |
| **Nama** | Putu Sanjaya Samba |
| **NIM** | 2401020087 |
| **Mata kuliah** | Pemrograman Mobile (IF23P1903) — UAS |
| **Judul aplikasi** | BangunTrack — Aplikasi Tracking Progres Proyek & Realisasi Biaya RAB |
| **Repository GitHub** | <https://github.com/putusanjayasamba/BangunTrack> |
| **APK release** | `build/app/outputs/flutter-apk/app-release.apk` (54,6 MB) · SHA-256 `8364F7417C28DD329BD5EBE915BF256A03C170BE662B031CE5A3A319D18DEA83` |
| **Video demo Loom** | *Tempel tautan video Loom 3–5 menit di sini setelah merekam.* |
| **Panduan mencoba APK** | [Panduan Mencoba APK](#panduan-mencoba-apk) — cara pasang APK dan alur uji langkah demi langkah |

Aplikasi Flutter untuk memantau proyek konstruksi, item pekerjaan Rencana Anggaran Biaya (RAB), progres fisik, realisasi biaya, dan dokumentasi foto pekerjaan secara lokal menggunakan SQLite.

## Fitur Utama

- **Autentikasi Lokal**: Registrasi, login, dan pemulihan sesi pengguna dengan hashing kata sandi PBKDF2 di database lokal.
- **Manajemen Proyek**: Tambah, ubah, pilih proyek aktif, dan hapus proyek beserta ringkasan progresnya.
- **Item Pekerjaan & RAB**: Kelola volume, satuan, dan harga satuan; bobot (%) dihitung otomatis dari `volume × harga satuan`.
- **Pembaruan Progres & Dokumentasi Foto**: Catat kenaikan progres (`0–100%`) beserta riwayat perubahan dan lampiran foto dokumentasi pekerjaan.
- **Realisasi Biaya & Peringatan Over-Budget**: Catat transaksi pengeluaran per item dan tampilkan peringatan jika realisasi melebihi batas anggaran berbasis progres.

## Pemetaan Struktur Folder

Aplikasi ini menggunakan folder `lib/models/` untuk seluruh model data dan pola **feature-first** (`data`, `domain`, `presentation`) untuk layanan, logika bisnis, halaman, dan komponen UI. Berikut pemetaannya terhadap struktur standar `models`, `services`/`logic`, `screens`, dan `widgets`:

| Kategori Umum | Lokasi di Repo | Isi Utama |
| --- | --- | --- |
| **Models** | `lib/models/` (`auth_models.dart`, `dashboard_models.dart`, `models.dart`) | `AuthUserInfo`, `AuthActionResult`, `AuthFailure`, `ProjectStatus`, `ProjectSummary`, `RabWorkItem`, `CostTransactionEntry`, `WorkItemPhotoEntry`, `ProgressHistoryEntry`, `ProjectCardMetrics`, `DashboardSnapshot` |
| **Services / Data** | `lib/core/services/` & `lib/features/*/data/` | `LocalDatabaseService`, `LocalAuthRepository`, `LocalProjectRepository`, `LocalWorkItemRepository`, `LocalProgressRepository`, `LocalCostRepository`, `LocalPhotoRepository`, `PhotoPickerService` |
| **Business Logic / Rules** | `lib/features/*/domain/` & `lib/features/dashboard/data/rab_calculations.dart` | `CostRules`, `ProgressRules`, `withComputedWeights`, `metricsFromItems`, `computeProjectMetrics` |
| **Screens / Pages** | `lib/features/*/presentation/pages/` | `LoginPage`, `RegisterPage`, `DashboardPage`, `ProjectsPage`, `WorkItemsPage`, `CostRealizationPage`, dan section view masing-masing fitur |
| **Widgets** | `lib/features/*/presentation/widgets/` | Komponen kartu KPI, sidebar, tabel item RAB, dialog edit/progres/foto, formulir & riwayat transaksi biaya |
| **App & Providers** | `lib/app/` & `lib/features/*/presentation/providers/` | Routing (`AppRoutes`), tema (`AppTheme`), `AuthController`, `DashboardController` |

## Aturan Bisnis Inti

1. **Perhitungan Nilai & Bobot RAB** (`lib/features/dashboard/data/rab_calculations.dart`)
   - Nilai item dihitung dari `volume × harga satuan`.
   - Bobot item dihitung proporsional terhadap total nilai RAB proyek (`(nilai item / total RAB) × 100`).
   - Progres keseluruhan proyek dihitung sebagai rata-rata tertimbang berdasarkan bobot item.
2. **Aturan Progres** (`lib/features/work_items/domain/progress_rules.dart`)
   - Nilai progres wajib berada di rentang `0–100`.
   - Progres hanya boleh tetap atau meningkat dibandingkan progres sebelumnya (`ProgressRules.validateTransition`).
3. **Aturan Realisasi Biaya** (`lib/features/cost_realization/domain/cost_rules.dart`)
   - Nominal transaksi realisasi wajib berhingga dan lebih besar dari `0` (`CostRules.validateAmount`).
   - Batas wajar realisasi mengikuti progres pekerjaan: `(progressPercent / 100) × rabValue` (`CostRules.progressBudgetLimit`).
   - Peringatan over-budget aktif hanya jika `realizationAmount > progressBudgetLimit` (`CostRules.isOverBudget`).

## Cara Menjalankan Aplikasi

Pastikan Flutter SDK (channel stable, Dart 3) sudah terpasang, lalu jalankan perintah berikut dari root proyek:

```bash
flutter pub get
flutter run
```

Atau untuk membangun APK release Android:

```bash
flutter build apk --release
```

## Menjalankan Analisis & Pengujian

Jalankan perintah berikut dari root proyek:

```bash
flutter pub get
flutter analyze
flutter test
```

Untuk menjalankan unit test aturan bisnis secara langsung (tanpa database):

```bash
flutter test test/cost_rules_test.dart test/progress_rules_test.dart test/rab_calculations_test.dart test/model_serialization_test.dart
```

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

## Panduan Mencoba APK

1. **Pasang**: salin `build/app/outputs/flutter-apk/app-release.apk` ke HP lalu buka, atau jalankan `adb install -r build/app/outputs/flutter-apk/app-release.apk` (uninstall versi lama dulu bila ikon lama masih tampil).
2. **Daftar & masuk**: register nama, email, kata sandi (min. 8 karakter), konfirmasi kata sandi, lalu login.
3. **Tambah proyek**: Data Proyek → `+ Tambah Proyek`, isi nama, kode, lokasi, tanggal mulai, lalu jadikan proyek aktif.
4. **Tambah 3 item RAB**: `Pondasi` `50 m3 × Rp1.000.000`, `Dinding` `200 m2 × Rp150.000`, `Atap` `100 m2 × Rp200.000` → total RAB `Rp100.000.000`, bobot `50% / 30% / 20%`.
5. **Update progres**: Pondasi `100%`, Dinding `50%`, Atap `0%` → progres proyek `65%`.
6. **Catat realisasi**: Realisasi Biaya → pilih `Dinding`, nominal `Rp18.000.000` → muncul peringatan (batas `Rp15.000.000`, kelebihan `Rp3.000.000`).
7. **Uji validasi**: coba ubah progres Dinding `50% → 40%` → ditolak dengan pesan `Progres tidak dapat diturunkan dari 50 menjadi 40.`
8. **Bonus & persistensi**: coba dokumentasi foto per item, lalu logout → tutup aplikasi → buka lagi → login; seluruh data tetap tersimpan.
