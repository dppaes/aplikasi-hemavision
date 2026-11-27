# Laporan Pengujian dan Evaluasi (Eksperimen)

Gunakan *template* ini untuk mencatat hasil pengujian model Anda. Data ini sangat penting untuk pengisian **Bab 4 (Hasil dan Pembahasan)** pada skripsi Anda.

## 1. Evaluasi Kinerja Klasifikasi (Data Testing)

Pengujian dilakukan menggunakan 10% *testing data* (400 citra) yang tidak pernah dilihat model saat pelatihan.

| Metrik Evaluasi | MobileNetV3-Large | ShuffleNetV2 |
| :--- | :---: | :---: |
| **Accuracy** | *[Isi nilai]* % | *[Isi nilai]* % |
| **Precision** | *[Isi nilai]* % | *[Isi nilai]* % |
| **Recall (Sensitivity)**| *[Isi nilai]* % | *[Isi nilai]* % |
| **F1-Score** | *[Isi nilai]* % | *[Isi nilai]* % |

### Confusion Matrix (Catatan Manual)
*   **MobileNetV3-Large:** TP = [...], TN = [...], FP = [...], FN = [...]
*   **ShuffleNetV2:** TP = [...], TN = [...], FP = [...], FN = [...]

---

## 2. Evaluasi Efisiensi Komputasi (On-Device)

Pengujian dilakukan secara langsung (*real-world testing*) pada perangkat **Android (Realme 7 - RAM 8GB, Helio G95)** menggunakan mode *Profile/Release* pada Flutter.

| Parameter Efisiensi | MobileNetV3-Large | ShuffleNetV2 | Pemenang (Paling Efisien) |
| :--- | :---: | :---: | :---: |
| **Ukuran File Model (.tflite)** | 8.04 MB (8.427.064 bytes) | 2.45 MB (2.565.156 bytes) | **ShuffleNetV2** (~69.5% lebih kecil) |
| **Waktu Inferensi (Latency)** | *[Isi nilai]* ms | *[Isi nilai]* ms | *[Model]* |
| **Penggunaan Memori (RAM)** | *[Isi nilai]* MB | *[Isi nilai]* MB | *[Model]* |
| **Beban Penggunaan CPU** | *[Isi nilai]* % | *[Isi nilai]* % | *[Model]* |

## 3. Kesimpulan Sementara (Untuk Skripsi)
*(Catat ringkasan Anda di sini, contoh: "Berdasarkan pengujian, ShuffleNetV2 lebih unggul di efisiensi memori, namun MobileNetV3-Large memiliki F1-Score yang lebih stabil untuk menekan nilai False Negative pada klasifikasi leukemia.")*