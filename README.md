# BangunTrack (`progres_proyek_rab`)

**Nama:** Putu Sanjaya Samba  
**NIM:** 2401020087  
**Judul Aplikasi:** BangunTrack — Aplikasi Tracking Progres Proyek & Realisasi Biaya RAB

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
