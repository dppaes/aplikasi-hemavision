import 'dart:io';

/// Enum untuk memilih arsitektur model CNN yang digunakan pada klasifikasi.
enum ModelArchitecture {
  mobileNetV3Large(
    id: 'mobilenetv3_large',
    displayName: 'MobileNetV3-Large',
    shortName: 'MobileNetV3',
    assetPath: 'assets/MobileNetV3_Large_ALL_HEM_CLAHE_float16.tflite',
    version: 'v1.1.0-clahe-fp16',
    quantization: 'Post-Training Float16',
    engineBadge: 'FP16 Edge',
    estimatedSizeMb: 5.77,
    float32SizeMb: 11.38,
    estimatedRamMb: 78,
    estimatedCpuPercent: 12.3,
    validationAccuracy: 84.00,
    validationPrecision: 84.50,
    validationRecall: 84.00,
    validationF1: 83.94,
    defaultLatencyMs: 302,
    benchmarkLatencyMs: 7.802151,
    benchmarkLatencyMinMs: 6.783841,
    benchmarkLatencyMaxMs: 11.673384,
    sizeReductionPercent: 49.27,
    totalParameters: '2.998.274',
    trainableParameters: '955.122',
    nonTrainableParameters: '2.043.152',
    pretrainingWeights: 'Pre-trained ImageNet, unfreeze 20 lapisan terakhir',
    trainingConfig:
        'AdamW (lr = 0,0001, wd = 0,01), Loss Sparse Categorical Crossentropy, Batch 32, Max 50 Epoch (stop epoch 35, best 25, 23,83 m)',
    bestTrainValAccuracy: '96,11% / 85,75%',
    testAccuracyKeras: '84,00%',
    testAccuracyTflite: '84,00%',
    testLoss: '0,3959',
    confusionMatrixAll:
        '156 benar (TP, Recall 78,00%, Precision 88,64%, F1 82,98%), 44 salah (FN)',
    confusionMatrixHem:
        '180 benar (TN, Recall 90,00%, Precision 80,36%, F1 84,91%), 20 salah (FP)',
    onDeviceBenchmarkDevice: 'Realme 7 (Helio G95)',
    onDeviceLatencyText: '302 ms',
    onDeviceRamText: '78 MB',
    onDeviceCpuText: '12,3%',
  ),
  shuffleNetV2(
    id: 'shufflenetv2',
    displayName: 'ShuffleNetV2',
    shortName: 'ShuffleNetV2',
    assetPath: 'assets/ShuffleNetV2_ALL_HEM_CLAHE_float16.tflite',
    version: 'v1.1.0-clahe-fp16',
    quantization: 'Post-Training Float16',
    engineBadge: 'Ultra-Light',
    estimatedSizeMb: 2.47,
    float32SizeMb: 4.83,
    estimatedRamMb: 54,
    estimatedCpuPercent: 9.8,
    validationAccuracy: 75.25,
    validationPrecision: 75.36,
    validationRecall: 75.25,
    validationF1: 75.22,
    defaultLatencyMs: 266,
    benchmarkLatencyMs: 15.220787,
    benchmarkLatencyMinMs: 7.580610,
    benchmarkLatencyMaxMs: 48.263675,
    sizeReductionPercent: 48.79,
    totalParameters: '1.271.834',
    trainableParameters: '645.114',
    nonTrainableParameters: '626.720',
    pretrainingWeights:
        'Pre-trained ImageNet (IMAGENET1K_V1), unfreeze 20 lapisan terakhir (setara MobileNetV3-Large)',
    trainingConfig:
        'AdamW (lr = 0,0001, wd = 0,01), Loss Sparse Categorical Crossentropy, Batch 32, Max 50 Epoch (stop epoch 28, best 18, 23,46 m)',
    bestTrainValAccuracy: '90,43% (epoch 27) / 85,12% (epoch 18)',
    testAccuracyKeras: '75,25%',
    testAccuracyTflite: '75,25%',
    testLoss: '0,4975',
    confusionMatrixAll:
        '157 benar (TP, Recall 78,50%, Precision 73,71%, F1 76,03%), 43 salah (FN)',
    confusionMatrixHem:
        '144 benar (TN, Recall 72,00%, Precision 77,01%, F1 74,42%), 56 salah (FP)',
    onDeviceBenchmarkDevice: 'Realme 7 (Helio G95)',
    onDeviceLatencyText: '266 ms (11,92% lebih cepat)',
    onDeviceRamText: '54 MB (30,77% lebih hemat)',
    onDeviceCpuText: '9,8%',
  );

  final String id;
  final String displayName;
  final String shortName;
  final String assetPath;
  final String version;
  final String quantization;
  final String engineBadge;
  final double estimatedSizeMb;
  final double float32SizeMb;
  final int estimatedRamMb;
  final double estimatedCpuPercent;
  final double validationAccuracy;
  final double validationPrecision;
  final double validationRecall;
  final double validationF1;
  final int defaultLatencyMs;
  final double benchmarkLatencyMs;
  final double benchmarkLatencyMinMs;
  final double benchmarkLatencyMaxMs;
  final double sizeReductionPercent;
  final String totalParameters;
  final String trainableParameters;
  final String nonTrainableParameters;
  final String pretrainingWeights;
  final String trainingConfig;
  final String bestTrainValAccuracy;
  final String testAccuracyKeras;
  final String testAccuracyTflite;
  final String testLoss;
  final String confusionMatrixAll;
  final String confusionMatrixHem;
  final String onDeviceBenchmarkDevice;
  final String onDeviceLatencyText;
  final String onDeviceRamText;
  final String onDeviceCpuText;

  const ModelArchitecture({
    required this.id,
    required this.displayName,
    required this.shortName,
    required this.assetPath,
    required this.version,
    required this.quantization,
    required this.engineBadge,
    required this.estimatedSizeMb,
    required this.float32SizeMb,
    required this.estimatedRamMb,
    required this.estimatedCpuPercent,
    required this.validationAccuracy,
    required this.validationPrecision,
    required this.validationRecall,
    required this.validationF1,
    required this.defaultLatencyMs,
    this.benchmarkLatencyMs = 0.0,
    this.benchmarkLatencyMinMs = 0.0,
    this.benchmarkLatencyMaxMs = 0.0,
    this.sizeReductionPercent = 0.0,
    required this.totalParameters,
    required this.trainableParameters,
    required this.nonTrainableParameters,
    required this.pretrainingWeights,
    required this.trainingConfig,
    required this.bestTrainValAccuracy,
    required this.testAccuracyKeras,
    required this.testAccuracyTflite,
    required this.testLoss,
    required this.confusionMatrixAll,
    required this.confusionMatrixHem,
    required this.onDeviceBenchmarkDevice,
    required this.onDeviceLatencyText,
    required this.onDeviceRamText,
    required this.onDeviceCpuText,
  });
}

/// Status keputusan aplikasi berdasarkan tingkat keyakinan (confidence score)
/// sesuai dengan arahan dosen tugas akhir:
/// 1. CONFIRMED    (confidence >= 90%) -> Hasil pasti terdeteksi (ALL atau HEM)
/// 2. UNCERTAIN    (70% <= confidence < 90%) -> Kemungkinan ALL/HEM, perlu konsultasi dokter ahli
/// 3. UNDETERMINED (confidence < 70%) -> Tidak dapat menentukan hasil karena confidence rendah
enum DecisionStatus {
  confirmed(
    code: 'CONFIRMED',
    displayStatus: 'HASIL TERDETEKSI',
    shortBadge: 'Terdeteksi',
  ),
  uncertain(
    code: 'UNCERTAIN',
    displayStatus: 'PERLU KONSULTASI',
    shortBadge: 'Perlu Konsultasi',
  ),
  undetermined(
    code: 'UNDETERMINED',
    displayStatus: 'TIDAK DAPAT MENENTUKAN',
    shortBadge: 'Tidak Menentu',
  );

  final String code;
  final String displayStatus;
  final String shortBadge;

  const DecisionStatus({
    required this.code,
    required this.displayStatus,
    required this.shortBadge,
  });
}

/// Mode operasional aplikasi sesuai arahan dosen tugas akhir:
/// 1. MODE PENELITIAN: Ditujukan untuk kebutuhan penelitian & pengujian komparasi model.
///    Menampilkan nama model, predicted class, confidence, P(ALL), P(HEM), dan komparasi dua model.
/// 2. MODE USER: Ditujukan untuk penggunaan skrining sederhana & etis.
///    Tidak menampilkan angka confidence/probabilitas teknis. Menampilkan ALL atau NORMAL,
///    serta pesan konsultasi dokter ahli jika berada dalam rentang ragu-ragu.
enum AppMode {
  user(
    id: 'user',
    displayName: 'Mode User',
    shortTitle: 'User',
    badgeText: 'MODE USER',
    description:
        'Tampilan skrining klinis sederhana (ALL / NORMAL) tanpa angka persentase teknis',
  ),
  penelitian(
    id: 'penelitian',
    displayName: 'Mode Penelitian',
    shortTitle: 'Penelitian',
    badgeText: 'MODE PENELITIAN',
    description:
        'Detail lengkap metrik riset, confidence score, probabilitas tensor P(ALL)/P(HEM), & komparasi arsitektur',
  );

  final String id;
  final String displayName;
  final String shortTitle;
  final String badgeText;
  final String description;

  const AppMode({
    required this.id,
    required this.displayName,
    required this.shortTitle,
    required this.badgeText,
    required this.description,
  });
}

/// Konfigurasi ambang batas (threshold) tingkat keyakinan (confidence) untuk Mode User.
///
/// CATATAN PENTING & TODO METODOLOGI PENELITIAN:
/// Nilai default highConfidenceThreshold = 0.90 (90%) dan uncertainConfidenceThreshold = 0.70 (70%)
/// di bawah ini merupakan nilai konfigurasi/contoh arahan awal dari dosen pembimbing.
///
/// TODO: Nilai threshold ini HARUS dikonfirmasi dan divalidasi berdasarkan referensi literatur
/// ilmiah atau evaluasi kurva ROC / analisis empiris dataset tugas akhir sebelum finalisasi naskah skripsi.
/// JANGAN mengklaim angka 0.90 dan 0.70 sebagai nilai ilmiah final tanpa sitasi referensi yang valid.
/// JANGAN menggunakan threshold 0.48 dari eksperimen biner Colab sebagai threshold antarmuka pengguna.
class ConfidenceThresholdConfig {
  /// Ambang batas tinggi (keputusan positif/definitif): default 0.90 (90%)
  /// TODO: Konfirmasi nilai ini berdasarkan referensi penelitian sebelum finalisasi tugas akhir.
  static const double defaultHighThreshold = 0.90;

  /// Ambang batas bawah (batas ragu-ragu vs tidak dapat menentukan): default 0.70 (70%)
  /// TODO: Konfirmasi nilai ini berdasarkan referensi penelitian sebelum finalisasi tugas akhir.
  static const double defaultUncertainThreshold = 0.70;

  /// Ambang batas tinggi untuk arsitektur MobileNetV3-Large (default 0.90)
  static const double mobileNetHighThreshold = 0.90;

  /// Ambang batas ragu-ragu untuk arsitektur MobileNetV3-Large (default 0.70)
  static const double mobileNetUncertainThreshold = 0.70;

  /// Ambang batas tinggi untuk arsitektur ShuffleNetV2 (default 0.90)
  static const double shuffleNetHighThreshold = 0.90;

  /// Ambang batas ragu-ragu untuk arsitektur ShuffleNetV2 (default 0.70)
  static const double shuffleNetUncertainThreshold = 0.70;

  /// Mengambil nilai ambang batas tinggi definitif sesuai arsitektur model
  static double getHighThreshold(ModelArchitecture architecture) {
    switch (architecture) {
      case ModelArchitecture.mobileNetV3Large:
        return mobileNetHighThreshold;
      case ModelArchitecture.shuffleNetV2:
        return shuffleNetHighThreshold;
    }
  }

  /// Mengambil nilai ambang batas bawah ragu-ragu sesuai arsitektur model
  static double getUncertainThreshold(ModelArchitecture architecture) {
    switch (architecture) {
      case ModelArchitecture.mobileNetV3Large:
        return mobileNetUncertainThreshold;
      case ModelArchitecture.shuffleNetV2:
        return shuffleNetUncertainThreshold;
    }
  }
}

/// Model data untuk menyimpan hasil klasifikasi dari satu arsitektur model TFLite
/// beserta status keputusan berbasis aturan ambang batas confidence (90% & 70%).
class ClassificationResult {
  /// File gambar mikroskopis yang dianalisis
  final File imageFile;

  /// Arsitektur model yang digunakan (MobileNetV3-Large atau ShuffleNetV2)
  final ModelArchitecture architecture;

  /// Label kelas dengan probabilitas tertinggi dari model: "ALL" atau "HEM"
  final String label;

  /// Nilai keyakinan (confidence score = max(allProb, hemProb)) dalam rentang [0.0, 1.0]
  final double confidence;

  /// Probabilitas spesifik untuk kelas ALL (Acute Lymphoblastic Leukemia) [0.0, 1.0]
  final double allProbability;

  /// Probabilitas spesifik untuk kelas HEM (Normal Hemopoietic) [0.0, 1.0]
  final double hemProbability;

  /// Waktu komputasi inferensi murni model TFLite dalam milidetik (ms)
  final int inferenceTimeMs;

  /// Waktu pre-processing citra (Resize + Normalisasi) dalam milidetik (ms)
  final int preprocessingTimeMs;

  /// Waktu pembuatan hasil klasifikasi
  final DateTime timestamp;

  /// Menandakan apakah hasil berasal dari interpreter TFLite asli atau mode simulasi fallback
  final bool isSimulatedFallback;

  /// Status keputusan aplikasi (CONFIRMED, UNCERTAIN, UNDETERMINED)
  final DecisionStatus? _decisionStatus;

  /// Teks prediksi akhir yang ditampilkan pada UI (misal: "ALL", "Kemungkinan ALL", atau "Tidak dapat menentukan")
  final String? _displayPrediction;

  /// Pesan rekomendasi/keputusan lengkap untuk pengguna
  final String? _decisionMessage;

  /// Keterangan singkat status keputusan
  final String? _decisionNote;

  const ClassificationResult({
    required this.imageFile,
    required this.architecture,
    required this.label,
    required this.confidence,
    required this.allProbability,
    required this.hemProbability,
    required this.inferenceTimeMs,
    required this.preprocessingTimeMs,
    required this.timestamp,
    this.isSimulatedFallback = false,
    DecisionStatus? decisionStatus,
    String? displayPrediction,
    String? decisionMessage,
    String? decisionNote,
  })  : _decisionStatus = decisionStatus,
        _displayPrediction = displayPrediction,
        _decisionMessage = decisionMessage,
        _decisionNote = decisionNote;

  /// Status keputusan aplikasi berdasarkan aturan confidence arahan dosen:
  /// - CONFIRMED jika confidence >= ambang batas tinggi arsitektur (default 90% / 0.90)
  /// - UNCERTAIN jika ambang batas bawah <= confidence < ambang batas tinggi (default 70% s/d <90%)
  /// - UNDETERMINED jika confidence < ambang batas bawah (default <70% / 0.70)
  DecisionStatus get decisionStatus {
    if (_decisionStatus != null) return _decisionStatus;
    final high = ConfidenceThresholdConfig.getHighThreshold(architecture);
    final uncertain =
        ConfidenceThresholdConfig.getUncertainThreshold(architecture);
    if (confidence >= high) return DecisionStatus.confirmed;
    if (confidence >= uncertain) return DecisionStatus.uncertain;
    return DecisionStatus.undetermined;
  }

  /// Teks hasil prediksi untuk tampilan antarmuka:
  /// - confidence >= high threshold -> "ALL" atau "HEM"
  /// - uncertain threshold <= confidence < high threshold -> "Kemungkinan ALL" atau "Kemungkinan HEM"
  /// - confidence < uncertain threshold -> "Tidak dapat menentukan"
  String get displayPrediction {
    if (_displayPrediction != null && _displayPrediction.isNotEmpty) {
      return _displayPrediction;
    }
    final high = ConfidenceThresholdConfig.getHighThreshold(architecture);
    final uncertain =
        ConfidenceThresholdConfig.getUncertainThreshold(architecture);
    if (confidence >= high) return label;
    if (confidence >= uncertain) return 'Kemungkinan $label';
    return 'Tidak dapat menentukan';
  }

  /// Pesan keputusan aplikasi sesuai arahan dosen:
  /// - confidence >= high: "Hasil terdeteksi sebagai $label."
  /// - uncertain <= confidence < high: "Kemungkinan $label, untuk kepastian silakan konsultasi ke dokter ahli."
  /// - confidence < uncertain: "Aplikasi tidak dapat menentukan hasil klasifikasi."
  String get decisionMessage {
    if (_decisionMessage != null && _decisionMessage.isNotEmpty) {
      return _decisionMessage;
    }
    final high = ConfidenceThresholdConfig.getHighThreshold(architecture);
    final uncertain =
        ConfidenceThresholdConfig.getUncertainThreshold(architecture);
    if (confidence >= high) {
      return 'Hasil terdeteksi sebagai $label.';
    } else if (confidence >= uncertain) {
      return 'Kemungkinan $label, untuk kepastian silakan konsultasi ke dokter ahli.';
    } else {
      return 'Aplikasi tidak dapat menentukan hasil klasifikasi.';
    }
  }

  /// Keterangan ringkas status keputusan untuk UI:
  /// - CONFIRMED: "Hasil terdeteksi definitif."
  /// - UNCERTAIN: "Untuk kepastian silakan konsultasi ke dokter ahli."
  /// - UNDETERMINED: "Tidak dapat menentukan."
  String get decisionNote {
    if (_decisionNote != null && _decisionNote.isNotEmpty) {
      return _decisionNote;
    }
    final high = ConfidenceThresholdConfig.getHighThreshold(architecture);
    final uncertain =
        ConfidenceThresholdConfig.getUncertainThreshold(architecture);
    if (confidence >= high) {
      return 'Hasil terdeteksi definitif.';
    } else if (confidence >= uncertain) {
      return 'Untuk kepastian silakan konsultasi ke dokter ahli.';
    } else {
      return 'Tidak dapat menentukan.';
    }
  }

  /// Kode status keputusan: "CONFIRMED", "UNCERTAIN", "UNDETERMINED"
  String get statusCode => decisionStatus.code;

  /// Label status keputusan: "HASIL TERDETEKSI", "PERLU KONSULTASI", "TIDAK DAPAT MENENTUKAN"
  String get statusText => decisionStatus.displayStatus;

  /// Helper boolean untuk status keputusan
  bool get isConfirmed => decisionStatus == DecisionStatus.confirmed;
  bool get isUncertain => decisionStatus == DecisionStatus.uncertain;
  bool get isUndetermined => decisionStatus == DecisionStatus.undetermined;

  /// Mengembalikan true jika kelas dengan probabilitas tertinggi adalah ALL
  bool get isLeukemia => label.toUpperCase() == 'ALL';

  /// Persentase confidence score dalam format 1 desimal (contoh: "96.3%") - dipertahankan untuk laporan/evaluasi internal
  String get confidencePercentageString =>
      '${(confidence * 100).toStringAsFixed(1)}%';

  /// Persentase confidence score dalam format 2 desimal (contoh: "97.00%") - dipertahankan untuk laporan/evaluasi internal
  String get confidencePercentage2Decimals =>
      '${(confidence * 100).toStringAsFixed(2)}%';

  /// Deskripsi klinis lengkap dari label prediksi
  String get fullDiagnosisTitle {
    switch (decisionStatus) {
      case DecisionStatus.confirmed:
        return isLeukemia
            ? 'Acute Lymphoblastic Leukemia (ALL)'
            : 'Normal Hemopoietic Cell (HEM)';
      case DecisionStatus.uncertain:
        return isLeukemia
            ? 'Kemungkinan Acute Lymphoblastic Leukemia (ALL)'
            : 'Kemungkinan Normal Hemopoietic Cell (HEM)';
      case DecisionStatus.undetermined:
        return 'Hasil Tidak Dapat Ditentukan';
    }
  }

  /// Status patologis singkat untuk badge UI
  String get clinicalStatusBadge {
    switch (decisionStatus) {
      case DecisionStatus.confirmed:
        return isLeukemia ? 'Patologis' : 'Normal';
      case DecisionStatus.uncertain:
        return isLeukemia ? 'Suspek Patologis' : 'Suspek Normal';
      case DecisionStatus.undetermined:
        return 'Tidak Menentu';
    }
  }

  // ===========================================================================
  // HELPER METODE KHUSUS MODE USER VS MODE PENELITIAN
  // Sesuai arahan dosen tugas akhir
  // ===========================================================================

  /// Label kelas untuk tampilan antarmuka Mode User:
  /// - ALL tetap ditampilkan sebagai "ALL"
  /// - HEM ditampilkan sebagai "NORMAL" sesuai arahan dosen
  String get userFacingLabel => isLeukemia ? 'ALL' : 'NORMAL';

  /// Hasil klasifikasi teks lengkap untuk MODE USER (Sederhana, etis, tanpa persentase):
  /// - confidence >= highThreshold:
  ///     ALL -> "ALL"
  ///     HEM -> "NORMAL"
  /// - uncertainThreshold <= confidence < highThreshold:
  ///     ALL -> "Kemungkinan ALL, untuk kepastian silakan konsultasi ke dokter ahli."
  ///     HEM -> "Kemungkinan NORMAL, untuk kepastian silakan konsultasi ke dokter ahli."
  /// - confidence < uncertainThreshold:
  ///     "Tidak dapat menentukan hasil."
  String getUserModeResult({
    double highThreshold = ConfidenceThresholdConfig.defaultHighThreshold,
    double uncertainThreshold =
        ConfidenceThresholdConfig.defaultUncertainThreshold,
  }) {
    if (confidence >= highThreshold) {
      return userFacingLabel;
    } else if (confidence >= uncertainThreshold) {
      return 'Kemungkinan $userFacingLabel, untuk kepastian silakan konsultasi ke dokter ahli.';
    } else {
      return 'Tidak dapat menentukan hasil.';
    }
  }

  /// Headline ringkas hasil untuk Mode User (misal: untuk teks besar di kartu hasil):
  /// - confidence >= highThreshold: "ALL" atau "NORMAL"
  /// - uncertainThreshold <= confidence < highThreshold: "Kemungkinan ALL" atau "Kemungkinan NORMAL"
  /// - confidence < uncertainThreshold: "Tidak dapat menentukan"
  String getUserModeHeadline({
    double highThreshold = ConfidenceThresholdConfig.defaultHighThreshold,
    double uncertainThreshold =
        ConfidenceThresholdConfig.defaultUncertainThreshold,
  }) {
    if (confidence >= highThreshold) {
      return userFacingLabel;
    } else if (confidence >= uncertainThreshold) {
      return 'Kemungkinan $userFacingLabel';
    } else {
      return 'Tidak dapat menentukan';
    }
  }

  /// Pesan anjuran/konsultasi untuk Mode User:
  /// - Jika ragu-ragu: "Untuk kepastian silakan konsultasi ke dokter ahli."
  /// - Jika di bawah threshold: "Aplikasi tidak dapat menentukan hasil karena confidence berada di bawah ambang batas aman."
  /// - Jika tinggi/positif: null
  String? getUserModeMessage({
    double highThreshold = ConfidenceThresholdConfig.defaultHighThreshold,
    double uncertainThreshold =
        ConfidenceThresholdConfig.defaultUncertainThreshold,
  }) {
    if (confidence >= highThreshold) {
      return null;
    } else if (confidence >= uncertainThreshold) {
      return 'Untuk kepastian silakan konsultasi ke dokter ahli.';
    } else {
      return 'Aplikasi tidak dapat menentukan hasil karena confidence berada di bawah ambang batas aman.';
    }
  }

  /// Format string persentase probabilitas ALL untuk MODE PENELITIAN (misal: "94.21%")
  String get allProbabilityPercentageString =>
      '${(allProbability * 100).toStringAsFixed(2)}%';

  /// Format string persentase probabilitas HEM untuk MODE PENELITIAN (misal: "5.79%")
  String get hemProbabilityPercentageString =>
      '${(hemProbability * 100).toStringAsFixed(2)}%';
}

/// Struktur data untuk menampung komparasi dua model (MobileNetV3-Large & ShuffleNetV2)
/// pada Mode Penelitian.
class ModelComparisonVerdict {
  final ClassificationResult mobileNetResult;
  final ClassificationResult shuffleNetResult;
  final bool isConsensus;
  final String statusDescription;

  const ModelComparisonVerdict({
    required this.mobileNetResult,
    required this.shuffleNetResult,
    required this.isConsensus,
    required this.statusDescription,
  });

  /// Prediksi string dari MobileNetV3-Large
  String get mobileNetPrediction => mobileNetResult.displayPrediction;

  /// Prediksi string dari ShuffleNetV2
  String get shuffleNetPrediction => shuffleNetResult.displayPrediction;

  /// Catatan akademis / deskripsi hasil evaluasi
  String get academicNote => statusDescription;

  /// Menggabungkan hasil inferensi MobileNetV3-Large dan ShuffleNetV2 untuk evaluasi penelitian.
  ///
  /// CATATAN PENTING & TODO METODOLOGI PENELITIAN:
  /// Aturan final penggabungan (decision fusion/ensemble) ketika kedua model berbeda verdict
  /// (misal: Model 1 ALL [CONFIRMED] vs Model 2 UNCERTAIN) BELUM ditetapkan dalam penelitian tugas akhir ini.
  ///
  /// Sesuai arahan dosen:
  /// - Tidak membuat aturan voting otomatis sepihak ("jika salah satu ALL maka final ALL").
  /// - Tidak mengklaim salah satu model lebih unggul secara apriori.
  /// - Tidak membuat pembobotan sembarangan (weighted average) tanpa dasar penelitian empiris.
  ///
  /// // TODO: Tentukan aturan final ketika verdict MobileNetV3-Large dan ShuffleNetV2
  /// // berbeda berdasarkan metodologi penelitian (misal: analisis sensitivitas ROC atau
  /// // evaluasi spesifisitas klinis pada dataset pengujian).
  static ModelComparisonVerdict combineModelResults({
    required ClassificationResult mobileNetResult,
    required ClassificationResult shuffleNetResult,
  }) {
    final bool consensus = mobileNetResult.label == shuffleNetResult.label;

    final String description;
    if (consensus) {
      final String cellType = mobileNetResult.isLeukemia
          ? 'Acute Lymphoblastic Leukemia (ALL)'
          : 'Normal Hemopoietic Cell (HEM)';
      description =
          'Kedua model sepakat mengklasifikasikan sel ini sebagai $cellType.';
    } else {
      description =
          'Prediksi model berbeda: MobileNetV3 (${mobileNetResult.label}) vs ShuffleNetV2 (${shuffleNetResult.label}). Perlu konfirmasi mikroskopis lebih lanjut.';
    }

    return ModelComparisonVerdict(
      mobileNetResult: mobileNetResult,
      shuffleNetResult: shuffleNetResult,
      isConsensus: consensus,
      statusDescription: description,
    );
  }
}

/// Exception khusus ketika pengguna mengunggah atau memotret gambar yang BUKAN
/// citra mikroskopis sel darah (Out-of-Distribution / Non-Blood Cell Image).
class InvalidBloodCellImageException implements Exception {
  final String reason;
  final double wrightGiemsaRatio;
  final double backgroundRatio;
  final double nonBloodColorRatio;

  const InvalidBloodCellImageException({
    required this.reason,
    required this.wrightGiemsaRatio,
    required this.backgroundRatio,
    required this.nonBloodColorRatio,
  });

  String get message => reason;

  @override
  String toString() => 'InvalidBloodCellImageException: $reason';
}
