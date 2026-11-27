# Log Perubahan (Changelog)

Semua perubahan penting pada proyek aplikasi **Leukemia Classifier (MobileNet vs ShuffleNet)** akan didokumentasikan di dalam file ini.

## [Unreleased]
- Pengujian komparasi final pada perangkat Realme 7.
- *Profiling* RAM dan CPU untuk Bab 4 Skripsi.

## [1.0.0] - 2026-XX-XX
*(Catatan: Ubah tanggal saat versi ini selesai)*

### Added (Ditambahkan)
- Inisialisasi awal proyek Flutter.
- Pembuatan rancangan UI (Layar Utama dan Layar Hasil).
- Integrasi *package* `image_picker` untuk akses galeri dan kamera.
- Integrasi *package* `tflite_flutter` untuk menjalankan *machine learning* di *mobile*.
- Penambahan aset model `.tflite` hasil kuantisasi `float16` ke dalam direktori `/assets/models/`.
- Logika *pre-processing* gambar (resizing 224x224, normalisasi [0,1]).

### Changed (Diubah)
- *(Belum ada perubahan)*

### Fixed (Diperbaiki)
- *(Belum ada perbaikan)*