# 🦷 DentixCare Mobile

Aplikasi mobile klinik gigi berbasis **Flutter** yang terintegrasi dengan sistem manajemen klinik **DentixCare** melalui REST API.

---

## 📱 Fitur Utama

- **🔐 Autentikasi** — Login & Registrasi pasien
- **🏠 Dashboard** — Ringkasan janji temu mendatang & notifikasi terbaru
- **📅 Janji Temu** — Buat, lihat, filter & batalkan janji temu
  - Filter: Semua | Menunggu | Disetujui | Ditolak & Batal
  - Pemilihan slot waktu otomatis disable slot yang sudah penuh / sudah lewat
- **🔔 Notifikasi** — Terima notifikasi konfirmasi & penolakan dari admin/dokter (pesan tampil lengkap)
- **📋 Rekam Medis** — Lihat riwayat rekam medis & rencana perawatan
- **🔄 Kontrol Pasien** — Jadwal kontrol ulang pasien
- **👤 Profil** — Lihat & edit profil, ganti password

---

## 🛠️ Tech Stack

| Teknologi             | Keterangan                          |
| --------------------- | ----------------------------------- |
| **Flutter**           | Framework UI cross-platform         |
| **Dart**              | Bahasa pemrograman                  |
| **HTTP**              | Koneksi REST API ke backend Laravel |
| **SharedPreferences** | Penyimpanan token autentikasi lokal |

---

## 🔗 Backend

Aplikasi ini terhubung ke backend Laravel:

- **Web Admin Panel:** [DentixCare Backend](https://github.com/rickyriotaro/DentixCare---Dental-Clinic-Management-System)
- **API Base URL:** `https://dentix.my.id/api`
- **Autentikasi:** Laravel Sanctum (Bearer Token)

---

## 🚀 Cara Menjalankan

### Prasyarat

- Flutter SDK ≥ 3.0
- Android Studio / VS Code
- Android Emulator atau perangkat fisik

### Instalasi

```bash
# Clone repository
git clone https://github.com/rickyriotaro/DentixCare-Mobile.git
cd DentixCare-Mobile

# Install dependencies
flutter pub get

# Jalankan aplikasi
flutter run
```

### Konfigurasi API

Ubah base URL di `lib/config/api_config.dart`:

```dart
static const String baseUrl = 'https://dentix.my.id/api';
```

---

## 📂 Struktur Folder

```
lib/
├── config/          # Konfigurasi API
├── pages/           # Halaman utama aplikasi
│   ├── create_appointment_page.dart
│   ├── appointment_detail_page.dart
│   ├── notifications_page.dart
│   └── ...
├── services/        # Service layer (HTTP calls)
│   ├── appointment_service.dart
│   ├── auth_service.dart
│   ├── notification_service.dart
│   └── ...
├── home_page.dart
├── janji_temu_page.dart
└── main.dart
```

---

## 👨‍💻 Developer

Dikembangkan sebagai bagian dari sistem **DentixCare** — Sistem Manajemen Klinik Gigi.

---

## 📄 Lisensi

Proyek ini dibuat untuk keperluan akademis / tugas akhir.
