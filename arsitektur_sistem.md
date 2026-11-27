# Arsitektur Sistem Aplikasi Klasifikasi Leukemia (ALL)

File ini mendokumentasikan rancangan arsitektur aplikasi mobile klasifikasi sel darah mikroskopis untuk mendeteksi *Acute Lymphoblastic Leukemia* (ALL). Aplikasi ini sepenuhnya berjalan secara lokal (*on-device*) tanpa memerlukan koneksi internet untuk proses inferensi.

## 1. Arsitektur Perangkat Lunak (Frontend & Backend On-Device)

Sistem dibagi menjadi dua lapisan utama yang berjalan di dalam satu lingkungan aplikasi Flutter:

### Frontend (Antarmuka Pengguna)
*   **Platform:** Flutter (Dart).
*   **Fungsi:** Berinteraksi langsung dengan pengguna (tenaga medis).
*   **Komponen Utama:**
    *   Layar Unggah (Kamera & Galeri).
    *   Layar Indikator Pemrosesan (Loading).
    *   Layar Hasil (Menampilkan gambar, label prediksi, *confidence score*, dan metrik perangkat).

### Backend (Pemrosesan On-Device)
*   **Platform:** TensorFlow Lite (TFLite) Interpreter.
*   **Fungsi:** Pusat manajemen data dan inferensi kecerdasan buatan.
*   **Komponen Utama:**
    *   Modul Pre-processing Citra.
    *   Interpreter Model (MobileNetV3-Large / ShuffleNetV2).
    *   Pengukur Metrik Kinerja (Waktu Inferensi, Penggunaan RAM/CPU).

## 2. Alur Penggunaan (Use Case)

1.  **Mengambil Foto:** Pengguna membuka aplikasi dan memilih sumber citra (Kamera atau Galeri).
2.  **Pra-pemrosesan:** Aplikasi secara otomatis memproses citra mentah agar sesuai dengan input model.
3.  **Klasifikasi:** Citra dimasukkan ke dalam model TFLite untuk diekstraksi fitur morfologinya.
4.  **Melihat Hasil Diagnosis:** Pengguna melihat hasil berupa prediksi kelas (ALL atau HEM).

## 3. Pipeline Pre-Processing Citra

Sebelum citra diproses oleh model, citra harus melewati tahap *pre-processing* wajib secara berurutan di dalam kode Dart:

1.  **Resizing (Penyesuaian Dimensi):**
    *   Semua gambar masukan diubah ukurannya secara seragam menjadi **224x224 piksel** menggunakan interpolasi bilinear.
2.  **Normalisasi (Penyesuaian Skala Nilai):**
    *   Nilai piksel asli [0, 255] dikonversi menjadi tipe data `Float32` pada rentang **[0, 1]**.
3.  **Contrast Enhancement (CLAHE):**
    *   Menerapkan *Contrast Limited Adaptive Histogram Equalization* untuk mempertegas batas struktur sel dan tekstur kromatin sebelum inferensi (jika diimplementasikan di *pipeline* inferensi *mobile*).