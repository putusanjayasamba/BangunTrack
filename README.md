<p align="center">
  <img src="assets/icons/banguntrack_launcher.svg" width="96" alt="Logo BangunTrack" />
</p>

# BangunTrack — Aplikasi Tracking Progres Proyek & RAB

Proyek **UAS Pemrograman Mobile (IF23P1903)** — aplikasi Flutter Android untuk kontraktor kecil memantau progres pekerjaan dan biaya terhadap RAB: data proyek, item pekerjaan RAB, update progres per item, pencatatan realisasi biaya per item, ringkasan progres & peringatan biaya, serta dokumentasi foto per item (fitur bonus).

Seluruh data tersimpan lokal di perangkat (SQLite `banguntrack.db`). Tidak ada backend.

## Identitas

| Item | Keterangan |
|---|---|
| **Nama** | Putu Sanjaya Samba |
| **NIM** | 2401020087 |
| **Mata kuliah** | Pemrograman Mobile (IF23P1903) — UAS |
| **Judul aplikasi** | BangunTrack — Aplikasi Tracking Progres Proyek & Realisasi Biaya RAB |
| **Repository GitHub** | <https://github.com/putusanjayasamba/BangunTrack> |
| **APK release** | `build/app/outputs/flutter-apk/app-release.apk` (54,6 MB) · SHA-256 `8364F7417C28DD329BD5EBE915BF256A03C170BE662B031CE5A3A319D18DEA83` |
| **Video demo Loom** | *Tempel tautan video Loom 3–5 menit di sini setelah merekam.* |
| **Panduan mencoba APK** | [Panduan mencoba APK](#panduan-mencoba-apk) — cara pasang APK + alur uji langkah demi langkah beserta hasil yang diharapkan |

## Screenshot aplikasi

Semua screenshot diambil langsung dari aplikasi **BangunTrack** yang berjalan pada perangkat Android. Berkas tersimpan di [`screenshots/`](screenshots).

| Login | Register | Dashboard |
|---|---|---|
| <img src="screenshots/01-Login.jpeg" alt="Halaman login" width="260"> | <img src="screenshots/02-Register.jpeg" alt="Halaman register" width="260"> | <img src="screenshots/03-Dashboard.jpeg" alt="Dashboard" width="260"> |
| Form masuk dengan email, kata sandi, dan tautan daftar | Buat akun dengan konfirmasi kata sandi | Ringkasan proyek aktif, KPI anggaran & realisasi, navigasi utama |

| Data Proyek | Item Pekerjaan & RAB | Realisasi Biaya |
|---|---|---|
| <img src="screenshots/04-Data%20Proyek.jpeg" alt="Daftar proyek" width="260"> | <img src="screenshots/05-Item%20Pekerjaan%20%26%20RAB.jpeg" alt="Item pekerjaan RAB" width="260"> | <img src="screenshots/06-Realisasi%20Biaya.jpeg" alt="Realisasi biaya" width="260"> |
| Tambah/ubah/hapus proyek dan pilih proyek aktif | Rincian volume, satuan, harga satuan, nilai & bobot RAB | Total realisasi, form catat transaksi, dan riwayat |

| Tambah Proyek | Tambah Item Pekerjaan | Edit Item Pekerjaan |
|---|---|---|
| <img src="screenshots/07-Tambah%20Proyek.jpeg" alt="Tambah proyek" width="260"> | <img src="screenshots/08-Tambah%20Item%20Pekerjaan.jpeg" alt="Tambah item pekerjaan" width="260"> | <img src="screenshots/09-Edit%20Item%20Pekerjaan.jpeg" alt="Edit item pekerjaan" width="260"> |
| Validasi nama, kode, lokasi, dan tanggal mulai | Bobot pekerjaan dihitung otomatis dari nilai RAB | Perubahan volume/harga langsung memperbarui bobot |

| Update Progres | Dokumentasi Foto (bonus) | Hapus Item Pekerjaan |
|---|---|---|
| <img src="screenshots/10-Update%20Progres.jpeg" alt="Update progres" width="260"> | <img src="screenshots/11-Dokumentasi%20Foto.jpeg" alt="Dokumentasi foto" width="260"> | <img src="screenshots/12-Hapus%20Item.jpeg" alt="Konfirmasi hapus item" width="260"> |
| Input progres (%) + realisasi biaya + catatan | Pilih/ambil foto, beri keterangan, lihat & hapus foto | Dialog konfirmasi sebelum menghapus item |

| Catat Transaksi | Peringatan Over-Budget | Progres Menurun Ditolak |
|---|---|---|
| <img src="screenshots/13-Catat%20Transaksi.jpeg" alt="Catat transaksi" width="260"> | <img src="screenshots/14-Peringatan%20Realisasi%20biaya%20Melebihi%20Progres.jpeg" alt="Peringatan realisasi melebihi progres" width="260"> | <img src="screenshots/15-progres-menurun-ditolak.jpeg" alt="Validasi progres menurun" width="260"> |
| Pilih item, tanggal, keterangan, dan nominal | Banner peringatan saat realisasi > nilai item × progres | Pesan error jelas ketika progres dikurangi |

| Logout | Daftar Item Pekerjaan |
|---|---|
| <img src="screenshots/16-Logout.jpeg" alt="Menu akun dan logout" width="260"> | <img src="screenshots/17-daftar%20item%20pekerjaan.jpeg" alt="Daftar item pekerjaan RAB" width="260"> |
| Popover detail akun dan tombol keluar | Kartu dengan volume, nilai RAB, realisasi, dan bobot pekerjaan |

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
- Nilai item (`volume × harga satuan`), total RAB, dan bobot pekerjaan (%) dihitung otomatis, tidak disimpan sebagai kolom terpisah.

### Update progres & dokumentasi foto (bonus)
- Update progres per item (`0–100%`) beserta catatan opsional dan riwayat perubahan (terbaru lebih dulu).
- Validasi rentang `0–100` dan larangan penurunan progres terhadap nilai sebelumnya.
- Dokumentasi foto per item pekerjaan: pilih dari galeri atau ambil lewat kamera (`image_picker`), tambahkan keterangan, lihat daftar foto tersimpan, dan hapus foto.

### Realisasi biaya & peringatan
- Catat transaksi realisasi biaya per item (nominal, tanggal, keterangan) dan tampilkan riwayat transaksi.
- Hitung total realisasi per item/proyek dan tampilkan banner peringatan bila realisasi melebihi `nilai item × progres item`, lengkap dengan selisih kelebihannya.

### Tampilan & navigasi
- Navigasi berbasis `Navigator` dengan 6 rute bernama: login, register, dashboard, data proyek, item pekerjaan, dan realisasi biaya.
- Responsif: navigasi bawah pada layar ponsel dan sidebar pada layar lebar.
- Tampilan untuk data kosong, sedang memuat (`CircularProgressIndicator`), dan error (pesan spesifik + tombol coba lagi).

## Aturan bisnis (sesuai spesifikasi UAS)

Implementasi aturan bisnis berada di kelas/fungsi Dart murni tanpa widget:

- `lib/models/dashboard_models.dart` → `RabWorkItem.rabValue`: **nilai item = volume × harga satuan**.
- `lib/features/dashboard/data/rab_calculations.dart` → `withComputedWeights`: **total RAB = Σ nilai semua item**; **bobot item = nilai item / total RAB**.
- `lib/features/dashboard/data/rab_calculations.dart` → `metricsFromItems`: **progres proyek = Σ (bobot item × progres item)**.
- `lib/features/work_items/domain/progress_rules.dart` → `ProgressRules`: **progres item 0–100% dan tidak boleh turun**.
- `lib/features/cost_realization/domain/cost_rules.dart` → `CostRules.progressBudgetLimit` & `isOverBudget`: **peringatan jika realisasi biaya item > nilai item × progres item**.

Contoh uji dari halaman UAS (semuanya masuk ke `test/`):
- Pondasi `50 m³ × Rp1.000.000`, dinding `200 m² × Rp150.000`, atap `100 m² × Rp200.000` → total RAB **Rp100.000.000** (bobot 50% / 30% / 20%) — `test/rab_calculations_test.dart`.
- Pondasi `100%`, dinding `50%`, atap `0%` → progres proyek **65%** — `test/rab_calculations_test.dart`.
- Dinding progres `50%` dengan realisasi `Rp18.000.000` → **muncul peringatan** (batas `Rp15.000.000`, kelebihan `Rp3.000.000`) — `test/cost_rules_test.dart`.
- Progres dinding diubah `50% → 40%` → **ditolak** — `test/progress_rules_test.dart`.

## Kepatuhan terhadap ketentuan UAS

| No | Ketentuan | Implementasi / bukti |
|---|---|---|
| 1 | Flutter stable terbaru + Dart 3 | Flutter 3.47.7 (channel stable) / Dart 3.13.5; `environment: sdk: ^3.13.5` di `pubspec.yaml` |
| 2 | Minimal 4 layar saling terhubung (Navigator/`go_router`) | 6 rute bernama `Navigator` di `lib/app/routes.dart`: login, register, dashboard, projects, work items, cost realization |
| 3 | Model data utama memiliki `fromMap` / `toMap` | `AuthUserInfo`, `ProjectSummary`, `RabWorkItem`, `CostTransactionEntry`, `WorkItemPhotoEntry`, `ProgressHistoryEntry` di `lib/models/` |
| 4 | Penyimpanan lokal persisten | `sqflite`: `banguntrack.db` (7 tabel) lewat `lib/core/services/local_database_service.dart`; data tetap ada setelah aplikasi ditutup |
| 5 | CRUD entitas utama | Proyek & item pekerjaan: Create, Read, Update, Delete lewat dialog/form + repository; foto & transaksi biaya juga dapat ditambah/dilihat/dihapus |
| 6 | Setiap form memiliki validasi + pesan error jelas | `lib/core/utils/input_validators.dart` + validator di tiap form; aturan bisnis melempar `StateError` dengan pesan spesifik (mis. `Progres tidak dapat diturunkan dari 50 menjadi 40.`) |
| 7 | State management Provider/Riverpod/Bloc | **Provider** (`provider: ^6.1.6`): `AuthController` & `DashboardController` (`ChangeNotifier`), dipasang lewat `ChangeNotifierProvider` di `lib/app/app.dart` |
| 8 | Logika dipisah dari UI; minimal folder `models`, `services`/`logic`, `screens`, `widgets` | `lib/models/`, `lib/core/services/` + `lib/features/*/data/`, `lib/features/*/domain/`, `lib/features/*/presentation/pages/`, `lib/features/*/presentation/widgets/`; rumus aturan bisnis tidak berada di widget |
| 9 | Aturan bisnis sebagai fungsi/kelas Dart biasa tanpa widget + minimal 5 unit test di `test/` | `CostRules`, `ProgressRules`, `withComputedWeights`, `metricsFromItems` murni Dart; **19 unit test aturan bisnis** + 8 unit test serialisasi model; total **124 pengujian lulus** |
| 10 | Tampilan kosong, memuat, dan error | Empty state pada daftar proyek/item/riwayat, `CircularProgressIndicator` saat memuat, `DashboardController.loadError` + tampilan error dengan tombol muat ulang |
| 11 | `flutter analyze` tanpa error | Hasil verifikasi terakhir: **No issues found!** |

## Menjalankan

Prasyarat: Flutter SDK (channel stable, Dart 3) dan Android SDK/perangkat atau emulator.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Build APK release:

```bash
flutter build apk --release
# hasil: build/app/outputs/flutter-apk/app-release.apk
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Catatan build:
- Folder `android/` sudah tersedia di repo (tidak perlu `flutter create` lagi).
- Build release memakai debug signing key bawaan template Flutter (cukup untuk UAS).
- APK release: 57.259.894 byte (54,6 MB), SHA-256 `8364F7417C28DD329BD5EBE915BF256A03C170BE662B031CE5A3A319D18DEA83`.

## Panduan mencoba APK

1. **Pasang APK**: salin `app-release.apk` ke HP lalu buka, atau jalankan `adb install -r build/app/outputs/flutter-apk/app-release.apk`. Uninstall versi lama terlebih dahulu bila ikon lama masih tampil.
2. **Buat akun**: register dengan nama, email, kata sandi (minimal 8 karakter), dan konfirmasi kata sandi; lalu masuk ke dashboard.
3. **Tambah proyek** (Data Proyek → `+ Tambah Proyek`): isi nama, kode, lokasi, dan tanggal mulai; jadikan proyek aktif.
4. **Tambah 3 item RAB** (Item Pekerjaan → `+ Tambah Item`):
   - `Pondasi`: volume `50`, satuan `m3`, harga satuan `1000000` → nilai `Rp50.000.000`
   - `Dinding`: volume `200`, satuan `m2`, harga satuan `150000` → nilai `Rp30.000.000`
   - `Atap`: volume `100`, satuan `m2`, harga satuan `200000` → nilai `Rp20.000.000`
   - Total RAB harus **`Rp100.000.000`** dengan bobot `50% / 30% / 20%`.
5. **Update progres**: Pondasi `100%`, Dinding `50%`, Atap `0%` → progres proyek di dashboard harus **`65%`**.
6. **Catat realisasi biaya** (Realisasi Biaya → `Catat Transaksi`): pilih `Dinding`, nominal `18000000` → muncul **peringatan biaya** (batas `Rp15.000.000`, kelebihan `Rp3.000.000`).
7. **Uji validasi progres**: coba ubah progres `Dinding` dari `50%` ke `40%` → ditolak dengan pesan `Progres tidak dapat diturunkan dari 50 menjadi 40.`
8. **Bonus foto**: buka dokumentasi foto pada sebuah item, pilih/ambil foto, simpan, lalu coba hapus.
9. **Uji persistensi**: logout, tutup aplikasi, buka lagi, dan login → seluruh proyek, item, progres, transaksi, dan foto tetap ada.

## Pengujian

```bash
flutter test
# 00:59 +124: All tests passed!
```

Total **124 pengujian lulus**, di antaranya:

- `test/rab_calculations_test.dart` — 6 unit test: bobot proporsional dari `volume × harga satuan` (Pondasi/Dinding/Atap → 50/30/20), progres proyek tertimbang (`65%`), pengelompokan per proyek, dan kasus total RAB nol.
- `test/progress_rules_test.dart` — 6 unit test: rentang `0–100`, transaksi naik/tetap diperbolehkan, penolakan penurunan (termasuk `50% → 40%` sesuai contoh UAS), dan pemulihan data progres rusak.
- `test/cost_rules_test.dart` — 7 unit test: validasi nominal, batas `(progress / 100) × nilai item`, peringatan realisasi `Rp18.000.000` pada Dinding `50%`, dan selisih kelebihan `Rp3.000.000`.
- `test/model_serialization_test.dart` — 8 unit test pemetaan `fromMap` / `toMap` seluruh model.
- `test/local_*_test.dart` & `test/dashboard_repository_test.dart` — unit test repository SQLite: CRUD proyek/item/biaya/progres/foto, aturan bisnis di level repository, dan persistensi setelah database dibuka ulang.
- `test/widget_test.dart`, `test/local_project_flow_test.dart`, `test/local_auth_flow_test.dart`, `test/responsive_layout_test.dart` — widget & alur test: form, navigasi, login/register/logout, error tampilan, dan tata letak ponsel 360–390 px.

## Struktur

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

## Database & migrasi

- Satu database lokal `banguntrack.db` (`schemaVersion = 1`) dengan 7 tabel: `users`, `app_session`, `projects`, `work_items`, `cost_transactions`, `progress_history`, `work_item_photos`.
- Seluruh foreign key memakai `ON DELETE CASCADE` dan `PRAGMA foreign_keys = ON` dijalankan pada setiap koneksi.
- Nilai turunan (bobot item, total realisasi, jumlah foto, metrik proyek) tidak disimpan, melainkan dihitung dari tabel terkait agar tidak pernah tidak konsisten.
- Menghapus data aplikasi akan menghapus akun lokal beserta seluruh data proyek pada perangkat tersebut.

## Catatan implementasi

- **Ikon aplikasi**: logo BangunTrack diambil langsung dari geometri `BangunTrackLogoPainter` (`lib/features/dashboard/presentation/widgets/dashboard_sidebar.dart`) dengan warna `AppTheme` (`#A3E635` & `#122B22`) di atas latar putih. Panah putih diberi garis tepi hijau gelap agar tetap terbaca di latar putih. Sumber vektor ada di `assets/icons/banguntrack_launcher.svg` dan seluruh ukuran ikon (Android, iOS, web, macOS, Windows) dihasilkan oleh `tools/generate_launcher_icons.py`.
- `README.md`, `assets/icons/`, `screenshots/`, dan `tools/` tidak memengaruhi APK; APK release di atas adalah build final dari kode pada commit terakhir.
- Foto dokumentasi dipilih melalui `image_picker` (galeri atau kamera) dan berkasnya disimpan lokal pada perangkat.

## Video demo & tanya jawab

- **Video demo Loom (3–5 menit)**: *belum direkam — tempel tautannya pada baris **Video demo Loom** di tabel Identitas di atas.*
- Urutan yang ditunjukkan dalam demo: login → tambah proyek → tambah 3 item RAB (total `Rp100.000.000`) → update progres (`65%`) → catat realisasi `Rp18.000.000` (peringatan) → coba turunkan progres `50% → 40%` (ditolak) → dokumentasi foto → logout/login (data persisten) → `flutter analyze` & `flutter test` (124 lulus).
- Saat tanya jawab, dosen dapat meminta mengubah satu aturan kecil (misalnya batas peringatan biaya) lalu menjalankan ulang unit test; aturan bisnis terpusat di `CostRules`, `ProgressRules`, dan `rab_calculations.dart` sehingga perubahan cukup dilakukan di satu tempat.
