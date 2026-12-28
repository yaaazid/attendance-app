# Hadirin

Absen dengan wajah dan lokasi. Satu kode Flutter untuk web, Android, dan iOS.

## Cara kerjanya

1. **Lihat ke kamera, lalu toleh ke dua arah.** Urutannya acak, jadi foto diam tidak bisa dipakai.
2. **Wajah dicocokkan** dengan yang terdaftar.
3. **Lokasi diperiksa.** Harus berada di dalam batas jarak kantor.
4. **Tercatat.** Satu absen masuk dan satu absen pulang per hari.

Gambar kamera diolah di perangkat. Yang disimpan hanya deretan angka ciri wajah, bukan fotonya.

## Mode coba

Tekan **Coba tanpa akun**. Semuanya disimpan di perangkat, riwayatnya diisi contoh, lokasinya bisa digeser sendiri, dan ada wajah simulasi untuk yang tidak mau menyalakan kamera.

## Menjalankan

Butuh Flutter 3.35 ke atas.

```bash
flutter pub get
flutter run
```

```bash
flutter test
```

Setiap push ke `main` membangun versi web lewat `.github/workflows/web.yml` (Settings, Pages, Source: **GitHub Actions**). APK Android dibuat oleh `.github/workflows/android.yml` dan bisa diunduh dari halaman Actions.

## Firebase

Akun sungguhan memakai Firebase Authentication (email dan kata sandi) dan Firestore.

| Koleksi | Isi |
| --- | --- |
| `users` | Nama, email, jabatan (`basic` atau `admin`), ciri wajah |
| `attendances` | Absen masuk dan pulang, satu dokumen per jenis per hari |
| `config` | Lokasi kantor, batas jarak, jam kerja |

- Jadikan seseorang admin dengan mengubah `role` menjadi `admin` di Firestore. Admin bisa mengatur kantor dari aplikasi.
- Pasang aturan keamanannya sebelum dipakai sungguhan:

```bash
firebase deploy --only firestore
```

- Di ponsel, model `mobilefacenet` diambil dari Firebase ML. Di web, mesinnya ada di `web/wajah`.
- Wajah didaftarkan sekali di web dan sekali di ponsel, karena mesin pembacanya berbeda.

Pencocokan wajah dan jarak dihitung di perangkat, jadi aplikasi ini belum cocok untuk tempat yang butuh pengamanan ketat.

## Susunan kode

| Folder | Isi |
| --- | --- |
| `lib/face` | Mesin pembaca wajah untuk web, ponsel, dan simulasi, serta pemeriksaan gerak |
| `lib/data` | Penyimpanan Firebase dan mode coba, pembaca lokasi |
| `lib/state` | Aturan absen |
| `lib/screens`, `lib/widgets` | Tampilan |

Gambar kantor dan karakter 3D dirender dengan Blender, skripnya ada di folder `blender`.

## Lisensi pihak lain

Pembaca wajah di web memakai [face-api](https://github.com/vladmandic/face-api) (MIT). Huruf Outfit memakai SIL OFL.
