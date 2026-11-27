# Konfigurasi dan Pelatihan Model

File ini mencatat seluruh parameter dan konfigurasi *hyperparameter* yang digunakan dalam tahap pelatihan (Training) untuk model **MobileNetV3-Large** dan **ShuffleNetV2**.

## 1. Spesifikasi Dataset
*   **Sumber:** Roboflow (Dataset Citra Mikroskopis Sel Darah / Peripheral Blood Smear).
*   **Total Data:** 4.000 citra (Balanced Dataset).
*   **Distribusi Kelas:**
    *   **ALL (Leukemia):** 2.000 citra
    *   **HEM (Normal):** 2.000 citra
*   **Data Splitting:** 70% Training (2.800 citra), 20% Validation (800 citra), 10% Testing (400 citra).

## 2. Konfigurasi Pelatihan (Hyperparameters)

Kedua arsitektur menggunakan konfigurasi yang identik untuk memastikan komparasi yang adil (*fair comparison*):

*   **Metode:** *Transfer Learning* (Bobot pre-trained ImageNet) + *Fine-Tuning* (Unfreeze top layers).
*   **Input Shape:** `224 x 224 x 3` (RGB).
*   **Optimizer:** Adam.
*   **Learning Rate:** `0.0001` (atau $1 \times 10^{-4}$).
*   **Loss Function:** *Binary Cross-entropy* (karena hanya terdapat 2 kelas: ALL dan HEM).
*   **Batch Size:** `32`.
*   **Epoch Maksimal:** `50`.
*   **Callbacks:** *Early Stopping* (Monitor: `val_loss`, Patience: 5-10 iterasi).

## 3. Konversi TensorFlow Lite (TFLite)

Untuk menjalankan model di perangkat *mobile* dengan sumber daya terbatas, model `SavedModel` / `.h5` dikonversi menggunakan pengaturan berikut:

*   **Framework:** TensorFlow Lite Converter.
*   **Teknik Optimasi:** *Post-Training Quantization* (Kuantisasi Pasca-Pelatihan).
*   **Tipe Presisi:** `Float16` (mereduksi presisi dari `float32` menjadi `float16`).
*   **Tujuan:** Memotong ukuran file model hingga 50% dan mempercepat proses komputasi GPU/CPU di *smartphone* Android tanpa degradasi akurasi yang signifikan.