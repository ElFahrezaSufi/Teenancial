# Teenancial

Teenancial adalah aplikasi manajemen keuangan Android berbasis Flutter dan Firebase yang dirancang khusus untuk membantu remaja dan pelajar mencatat, merencanakan, serta memahami keuangan harian secara mandiri, rapi, dan menyenangkan bersama maskot **Feen**.

## Fitur Utama

- **Autentikasi & Keamanan Akun:** Daftar dan masuk menggunakan Email/Password (dengan verifikasi email wajib, deteksi typo domain, batal pendaftaran jika salah email, dan lupa password anti-enumerasi) maupun **Google Sign-In**, dilengkapi ganti password ber-reautentikasi dan **Hapus Akun Permanen** beserta pembersihan menyeluruh seluruh data Firestore.
- **Onboarding Saldo Awal & Manajemen Dompet:** Pengaturan saldo awal dompet saat pertama masuk (terpisah dari pemasukan laporan), pengelolaan dompet **Tunai**, **Rekening & E-Wallet**, dan **Kartu**, serta pencatatan penyesuaian saldo otomatis saat edit dompet.
- **Pencatatan Transaksi & Pinjaman Atomik:** Pemasukan, pengeluaran, transfer internal/eksternal, serta pinjaman (**Hutang** & **Piutang**) dengan cicilan bertahap, pelunasan penuh, pembatalan cicilan, dan sinkronisasi saldo atomik menggunakan transaksi *Cloud Firestore*.
- **Daftar Kontak & Riwayat Aktivitas:** Pengelolaan kontak teman/pihak terkait untuk transfer dan pinjaman, pembaruan nama kontak otomatis pada transaksi tertaut, pencarian & filter berlapis pada **Semua Aktivitas**, serta date range picker khusus.
- **Target Menabung (*Allocation Model*) & Saving Planner:** Alokasi tabungan dan penarikan dana secara atomik per target impian (dengan foto terkompresi via Cloudinary, penyematan target utama di Beranda, kalkulator estimasi setoran harian/mingguan/bulanan, dan penyelesaian target menjadi pengeluaran).
- **Transaksi Berulang (*Recurring Transactions*):** Penjadwalan otomatis (harian, mingguan, bulanan, tahunan) dengan eksekusi *catch-up* idempoten saat aplikasi dibuka.
- **Kategori Kustom:** Pembuatan, pengubahan, dan penghapusan kategori kustom (dengan pilihan ikon & warna) untuk setiap jenis transaksi.
- **Laporan Keuangan, Proyeksi Saldo, & Ekspor Data:** Grafik tren saldo aktual, proyeksi perkiraan saldo minggu depan deterministik di Beranda, proporsi kategori (*Donut Chart*), perbandingan pemasukan vs pengeluaran 6 bulan terakhir (*Bar Chart*), wawasan singkat otomatis, serta ekspor riwayat & laporan ke format **CSV** dan **PDF**.
- **Notifikasi & Pengingat Lokal:** Pengingat jatuh tempo pinjaman terjadwal (H-1 dan Hari-H pukul 09.00), notifikasi instan transaksi pinjaman, serta pengingat harian pencatatan transaksi & misi Feen.
- **Ruang Belajar, Gamifikasi Misi & XP, & Lemari Feen:** Materi edukasi literasi finansial & kuis berbasis Firestore, sistem Misi Harian/Mingguan/Bulanan/Sekali Selesai, *streak* harian, kenaikan Level/XP, dan kustomisasi aksesoris serta bingkai avatar di **Lemari Feen**.
- **Asisten AI "Tanya Feen" (Gemini API):** Chatbot finansial personal berbasis **Google Gemini API** yang membaca ringkasan konteks keuangan langsung (tanpa mengirim PII seperti email/UID), mendukung personalisasi status pendidikan/pekerjaan & gaya bahasa Feen, riwayat obrolan multi-sesi di Firestore, dan pintasan kontekstual dari Laporan, Target, dan Ruang Belajar.
- **Mode Offline (*Read-Only Cache*) & Observabilitas:** Banner status koneksi global, baca cepat dari cache lokal Firestore saat offline, pengamanan ramah untuk aksi tulis saat offline, sinkronisasi otomatis saat kembali online, global error boundary, `AppLogger` terstruktur ber-sanitasi PII, serta integrasi **Firebase Crashlytics** untuk pemantauan error di APK rilis.
- **Cek Pembaruan & Transparansi Privasi:** Pemeriksaan pembaruan aplikasi otomatis (senyap 1x per sesi saat online) maupun manual lewat **Akun -> Tentang Teenancial -> Cek Pembaruan** langsung dari **GitHub Releases** dengan tautan unduh APK satu klik, serta ringkasan **Kebijakan Privasi** yang mudah diakses di halaman Akun.

## Link Mockup Figma
https://www.figma.com/design/nfQywNBZm9SyGnhbZtiyUR/Pemmob?node-id=0-1&t=Rq1zP98X5FWPIEVN-1

## Preview Aplikasi
|  |  |  |
|:---:|:---:|:---:|
| <img src="assets/readme/1.jpeg" width="100%"> | <img src="assets/readme/2.jpeg" width="100%"> | <img src="assets/readme/3.jpeg" width="100%"> |
| <img src="assets/readme/4.jpeg" width="100%"> | <img src="assets/readme/5.jpeg" width="100%"> | <img src="assets/readme/6.jpeg" width="100%"> |

## Kelompok Pura-Pura Galiat (KOM C)

1. El Fahreza Sufi - 241401042
2. Pocut Qanitah Putroe Azizul - 241401105
3. Valmai Imtiyaz - 241401135

---

## Unduh Aplikasi (Android)

Ingin langsung mencoba Teenancial di perangkat Android tanpa melakukan build dari kode sumber?

1. Buka halaman rilis terbaru: [Teenancial Latest Release](https://github.com/ElFahrezaSufi/Teenancial/releases/latest).
2. Unduh file `Teenancial-vX.Y.Z.apk` pada bagian **Assets** (minimal **Android 7.0 / API 24**).
3. Buka file `.apk` di perangkat Android dan izinkan pemasangan dari sumber ini bila diminta.
4. *(Untuk pembaruan berikutnya)* Pengguna versi `v1.0.1` ke atas otomatis mendapatkan notifikasi dialog **Pembaruan Tersedia** di dalam aplikasi saat rilis baru terbit, atau dapat memeriksa manual melalui **Akun -> Tentang Teenancial -> Cek Pembaruan**.

---

## Prasyarat Lingkungan (Setup)

Untuk menjalankan atau mem-build proyek ini, pastikan lingkungan pengembangan memenuhi spesifikasi berikut:

- **Flutter SDK:** `3.50.0` (channel `stable`, Dart SDK `>= 3.14.0`). Jalankan `flutter upgrade` bila versi lokal masih di bawah `3.50.0`.
- **Java / JDK:** JDK `21` (diperlukan oleh Gradle `9.5.0` & AGP `9.3.1`, dengan bytecode target Java `17` dan Kotlin `2.4.20`).
- **Android SDK:** Compile SDK `37`, Min SDK `24` (Android 7.0+), dengan *Core Library Desugaring* aktif.
- **Layanan Cloud (Free Tier):**
  - **Firebase Authentication** (Email/Password & Google Sign-In) dan **Cloud Firestore** (konfigurasi klien publik di `lib/firebase_options.dart` dan `android/app/google-services.json`, aturan keamanan di `firestore.rules`).
  - **Google AI Studio (Gemini API)** untuk fitur **Tanya Feen** (disuntikkan lewat `dart_defines.json`, tidak disimpan di Git).
  - **Cloudinary** (*Unsigned Upload Preset* `Teenancial` untuk foto profil & gambar target menabung, dikonfigurasi di `lib/config/app_constants.dart`).

---

## Struktur Proyek Singkat

```text
Teenancial/
|-- .github/workflows/
|   |-- ci.yml                  # CI otomatis: flutter analyze + flutter test
|   `-- release-android.yml     # CD otomatis: build APK rilis + GitHub Releases
|-- android/                    # Konfigurasi Android (signing, ProGuard/R8, keep.xml)
|-- assets/                     # Font Inter, ikon SVG/PNG, aset maskot & aksesoris Feen
|-- firebase_content/           # Skrip seed konten Ruang Belajar Firestore
|-- lib/
|   |-- config/                 # Konstanta, route, dan konfigurasi Gemini API
|   |-- data/                   # Katalog kategori, ikon, misi, Feen, knowledge base
|   |-- models/                 # Model domain immutable + serialisasi Firestore
|   |-- providers/              # State management (Provider / ChangeNotifier)
|   |-- repositories/           # Akses Firestore, Auth, dan Cloudinary
|   |-- routes/                 # Konfigurasi GoRouter & auth guard
|   |-- screens/                # Halaman aplikasi
|   |-- services/               # Firestore, Connectivity, Gemini, Cloudinary, Notifikasi, Update
|   |-- theme/                  # Palet warna & tipografi Teenancial
|   |-- utils/                  # Formatter, kalkulator, logger, error mapper, ekspor
|   `-- widgets/                # Komponen UI reusable
|-- test/                       # Unit test & widget test (models, providers, services, UI)
|-- dart_defines.example.json   # Template konfigurasi runtime lokal
`-- firestore.rules             # Aturan keamanan & validasi skema Cloud Firestore
```

---

## Cara Menjalankan Aplikasi (Development)

1. Clone repositori dan masuk ke direktori proyek:
   ```bash
   git clone https://github.com/ElFahrezaSufi/Teenancial.git
   cd Teenancial
   ```
2. Unduh seluruh dependensi Flutter:
   ```bash
   flutter pub get
   ```
3. Siapkan file rahasia lokal untuk **Tanya Feen (Gemini API)** (diabaikan oleh `.gitignore`):
   - Salin `dart_defines.example.json` menjadi `dart_defines.json`.
   - Isi `GEMINI_API_KEY` dengan API key gratis dari [Google AI Studio](https://aistudio.google.com/apikey).
4. Jalankan analisis statis dan seluruh pengujian:
   ```bash
   flutter analyze --no-pub
   flutter test --no-pub
   ```
5. Jalankan aplikasi di emulator atau perangkat Android:
   ```bash
   flutter run --dart-define-from-file=dart_defines.json
   ```

---

## Cara Membuat APK Rilis Secara Lokal

1. (Opsional untuk rilis bertanda tangan asli) Salin `android/key.properties.example` menjadi `android/key.properties` dan arahkan ke file keystore `.jks` lokal (keduanya otomatis diabaikan oleh `.gitignore`). Jika `android/key.properties` belum ada, Gradle otomatis fallback ke debug key untuk pengujian lokal.
2. Jalankan perintah build rilis Android (R8 minify & resource shrinking aktif):
   ```bash
   flutter build apk --release --dart-define-from-file=dart_defines.json --dart-define=APP_VERSION=1.0.0
   ```
3. File APK hasil build tersedia di:
   `build/app/outputs/flutter-apk/app-release.apk`

---

## Rilis Otomatis APK via GitHub Actions CI/CD

Repositori ini dilengkapi 2 workflow di `.github/workflows/`:

1. **`ci.yml` (Flutter CI):** Berjalan otomatis pada `push` dan `pull_request` untuk memastikan `flutter analyze --no-pub` dan `flutter test --no-pub` selalu hijau.
2. **`release-android.yml` (Release Android APK):** Menjalankan quality gate (`analyze` + `test`), mendekode release keystore dan `GEMINI_API_KEY` dari GitHub Secrets, membangun Universal APK rilis bertanda tangan asli, menghitung checksum `SHA256SUMS.txt`, dan menerbitkannya otomatis ke **GitHub Releases**.

### Setup Sekali Jalan Sebelum Rilis Pertama

#### 1. Buat Release Keystore (Sekali Saja, Simpan Aman di Luar Git)
```bash
keytool -genkey -v -keystore upload-keystore.jks \
  -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
Konversi `upload-keystore.jks` ke satu baris Base64:
- **Windows PowerShell:**
  ```powershell
  [Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks")) | Set-Clipboard
  ```
- **macOS / Linux:**
  ```bash
  base64 -w 0 upload-keystore.jks
  ```

#### 2. Ambil Fingerprint SHA-1 & SHA-256 lalu Daftarkan di Firebase Console
```bash
keytool -list -v -keystore upload-keystore.jks -alias upload
```
1. Buka **Firebase Console -> Project Settings -> Your apps -> Android (`com.example.teenancial`) -> Add fingerprint**, lalu tempel **SHA-1** dan **SHA-256** dari release keystore.
2. **Unduh ulang `google-services.json`** dan timpa `android/app/google-services.json`, lalu commit ke repositori agar **Google Sign-In** pada APK hasil GitHub Actions berjalan mulus. *(Catatan: `google-services.json` adalah konfigurasi klien publik dan memang tetap terlacak di Git, bukan di `.gitignore`.)*

#### 3. Tambahkan GitHub Repository Secrets
Buka **GitHub Repo -> Settings -> Secrets and variables -> Actions -> New repository secret**, lalu tambahkan 5 secret wajib:

| Nama Secret | Isi |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Output Base64 satu baris dari `upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | Password keystore (`storePassword`) |
| `ANDROID_KEY_ALIAS` | Alias key (contoh: `upload`) |
| `ANDROID_KEY_PASSWORD` | Password alias key (`keyPassword`) |
| `GEMINI_API_KEY` | API key Google AI Studio untuk fitur Tanya Feen |

*(Opsional: `GEMINI_MODEL` dan `GEMINI_FALLBACK_MODEL` bila ingin menimpa model default.)*

#### 4. Deploy Firestore Security Rules, Aktifkan Crashlytics, & Batasi Preset Cloudinary
- Deploy `firestore.rules` ke Firebase melalui CLI (`firebase deploy --only firestore:rules`) atau tempel langsung di **Firebase Console -> Firestore Database -> Rules -> Publish**.
- Aktifkan **Firebase Crashlytics** sekali klik di **Firebase Console -> Build -> Crashlytics -> Enable Crashlytics** agar laporan crash dari APK rilis terkumpul otomatis.
- Di **Cloudinary Dashboard -> Settings -> Upload -> Upload presets (`Teenancial`)**, aktifkan pembatasan format (`jpg,jpeg,png,webp`), ukuran maksimum (`5 MB`), dan folder tujuan khusus (mis. `teenancial`).
- *(Jika membatasi API key Firebase di Google Cloud Console)* Pastikan `Browser key` mengizinkan `https://<project-id>.firebaseapp.com/*` pada *Website restrictions* agar tautan **Verifikasi Email** dan **Reset Password** Firebase Auth berjalan lancar.

#### 5. Memicu Rilis APK ke GitHub Releases
- **Otomatis lewat Git Tag (direkomendasikan):**
  ```bash
  git tag v1.0.0
  git push origin v1.0.0
  ```
- **Manual lewat GitHub UI:** Buka tab **Actions -> Release Android APK -> Run workflow**, masukkan tag (mis. `v1.0.0`), lalu jalankan.

Setelah workflow selesai, file `Teenancial-v1.0.0.apk` dan `SHA256SUMS.txt` otomatis tersedia pada halaman **Releases** repositori GitHub.
