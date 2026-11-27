import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_all_dan_hem/models/classification_result.dart';

void main() {
  group('Pengujian 6 Skenario: Mode User vs Mode Penelitian', () {
    final dummyFile = File('dummy_cell.jpg');

    // =========================================================================
    // SKENARIO 1: ALL Confidence Tinggi (>= 90%)
    // =========================================================================
    test('Skenario 1: ALL Confidence Tinggi (P(ALL)=96.50%, P(HEM)=3.50%)', () {
      final result = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        label: 'ALL',
        confidence: 0.965,
        allProbability: 0.965,
        hemProbability: 0.035,
        inferenceTimeMs: 41,
        preprocessingTimeMs: 14,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );

      // 1. Data Internal Utuh
      expect(result.confidence, 0.965);
      expect(result.allProbability, 0.965);
      expect(result.hemProbability, 0.035);
      expect(result.decisionStatus, DecisionStatus.confirmed);

      // 2. MODE USER: Menampilkan "ALL", TANPA angka persentase
      expect(result.getUserModeHeadline(), 'ALL');
      expect(result.getUserModeResult(), 'ALL');
      expect(result.getUserModeMessage(), isNull);
      expect(result.getUserModeResult().contains('%'), isFalse);

      // 3. MODE PENELITIAN: Menampilkan nama model, confidence, dan probabilitas tensor
      expect(result.architecture.displayName, 'MobileNetV3-Large');
      expect(result.label, 'ALL');
      expect(result.confidencePercentage2Decimals, '96.50%');
      expect(result.allProbabilityPercentageString, '96.50%');
      expect(result.hemProbabilityPercentageString, '3.50%');
    });

    // =========================================================================
    // SKENARIO 2: HEM Confidence Tinggi (>= 90%) -> User Melihat "NORMAL"
    // =========================================================================
    test('Skenario 2: HEM Confidence Tinggi (P(HEM)=94.80%, P(ALL)=5.20%)', () {
      final result = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.shuffleNetV2,
        label: 'HEM',
        confidence: 0.948,
        allProbability: 0.052,
        hemProbability: 0.948,
        inferenceTimeMs: 28,
        preprocessingTimeMs: 12,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );

      // 1. Data Internal Utuh
      expect(result.confidence, 0.948);
      expect(result.allProbability, 0.052);
      expect(result.hemProbability, 0.948);
      expect(result.decisionStatus, DecisionStatus.confirmed);

      // 2. MODE USER: HEM ditampilkan sebagai "NORMAL", TANPA angka persentase
      expect(result.userFacingLabel, 'NORMAL');
      expect(result.getUserModeHeadline(), 'NORMAL');
      expect(result.getUserModeResult(), 'NORMAL');
      expect(result.getUserModeMessage(), isNull);
      expect(result.getUserModeResult().contains('%'), isFalse);

      // 3. MODE PENELITIAN: Menampilkan HEM, confidence, dan tensor probabilitas
      expect(result.architecture.displayName, 'ShuffleNetV2');
      expect(result.label, 'HEM');
      expect(result.confidencePercentage2Decimals, '94.80%');
      expect(result.allProbabilityPercentageString, '5.20%');
      expect(result.hemProbabilityPercentageString, '94.80%');
    });

    // =========================================================================
    // SKENARIO 3: ALL Confidence Ragu-ragu (70% <= conf < 90%)
    // =========================================================================
    test('Skenario 3: ALL Confidence Ragu (P(ALL)=82.40%, P(HEM)=17.60%)', () {
      final result = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        label: 'ALL',
        confidence: 0.824,
        allProbability: 0.824,
        hemProbability: 0.176,
        inferenceTimeMs: 43,
        preprocessingTimeMs: 15,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );

      // 1. Data Internal Utuh
      expect(result.confidence, 0.824);
      expect(result.allProbability, 0.824);
      expect(result.hemProbability, 0.176);
      expect(result.decisionStatus, DecisionStatus.uncertain);

      // 2. MODE USER: "Kemungkinan ALL" + pesan konsultasi dokter ahli
      expect(result.getUserModeHeadline(), 'Kemungkinan ALL');
      expect(
        result.getUserModeResult(),
        'Kemungkinan ALL, untuk kepastian silakan konsultasi ke dokter ahli.',
      );
      expect(
        result.getUserModeMessage(),
        'Untuk kepastian silakan konsultasi ke dokter ahli.',
      );
      expect(result.getUserModeResult().contains('%'), isFalse);

      // 3. MODE PENELITIAN: Angka confidence dan probabilitas tetap terlihat
      expect(result.confidencePercentage2Decimals, '82.40%');
      expect(result.allProbabilityPercentageString, '82.40%');
      expect(result.hemProbabilityPercentageString, '17.60%');
    });

    // =========================================================================
    // SKENARIO 4: HEM Confidence Ragu-ragu (70% <= conf < 90%)
    // =========================================================================
    test('Skenario 4: HEM Confidence Ragu (P(HEM)=76.10%, P(ALL)=23.90%)', () {
      final result = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.shuffleNetV2,
        label: 'HEM',
        confidence: 0.761,
        allProbability: 0.239,
        hemProbability: 0.761,
        inferenceTimeMs: 31,
        preprocessingTimeMs: 13,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );

      // 1. Data Internal Utuh
      expect(result.confidence, 0.761);
      expect(result.allProbability, 0.239);
      expect(result.hemProbability, 0.761);
      expect(result.decisionStatus, DecisionStatus.uncertain);

      // 2. MODE USER: "Kemungkinan NORMAL" + pesan konsultasi dokter ahli
      expect(result.userFacingLabel, 'NORMAL');
      expect(result.getUserModeHeadline(), 'Kemungkinan NORMAL');
      expect(
        result.getUserModeResult(),
        'Kemungkinan NORMAL, untuk kepastian silakan konsultasi ke dokter ahli.',
      );
      expect(
        result.getUserModeMessage(),
        'Untuk kepastian silakan konsultasi ke dokter ahli.',
      );
      expect(result.getUserModeResult().contains('%'), isFalse);

      // 3. MODE PENELITIAN: Angka confidence dan probabilitas tetap terlihat
      expect(result.confidencePercentage2Decimals, '76.10%');
      expect(result.allProbabilityPercentageString, '23.90%');
      expect(result.hemProbabilityPercentageString, '76.10%');
    });

    // =========================================================================
    // SKENARIO 5: ALL Confidence Rendah (< 70%)
    // =========================================================================
    test('Skenario 5: ALL Confidence Rendah (P(ALL)=58.20%, P(HEM)=41.80%)',
        () {
      final result = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        label: 'ALL',
        confidence: 0.582,
        allProbability: 0.582,
        hemProbability: 0.418,
        inferenceTimeMs: 44,
        preprocessingTimeMs: 16,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );

      // 1. Data Internal Utuh
      expect(result.confidence, 0.582);
      expect(result.allProbability, 0.582);
      expect(result.hemProbability, 0.418);
      expect(result.decisionStatus, DecisionStatus.undetermined);

      // 2. MODE USER: "Tidak dapat menentukan hasil."
      expect(result.getUserModeHeadline(), 'Tidak dapat menentukan');
      expect(result.getUserModeResult(), 'Tidak dapat menentukan hasil.');
      expect(result.getUserModeResult().contains('%'), isFalse);

      // 3. MODE PENELITIAN: Angka confidence dan probabilitas tetap tersimpan
      expect(result.confidencePercentage2Decimals, '58.20%');
      expect(result.allProbabilityPercentageString, '58.20%');
      expect(result.hemProbabilityPercentageString, '41.80%');
    });

    // =========================================================================
    // SKENARIO 6: HEM Confidence Rendah (< 70%)
    // =========================================================================
    test('Skenario 6: HEM Confidence Rendah (P(HEM)=63.50%, P(ALL)=36.50%)',
        () {
      final result = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.shuffleNetV2,
        label: 'HEM',
        confidence: 0.635,
        allProbability: 0.365,
        hemProbability: 0.635,
        inferenceTimeMs: 29,
        preprocessingTimeMs: 12,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );

      // 1. Data Internal Utuh
      expect(result.confidence, 0.635);
      expect(result.allProbability, 0.365);
      expect(result.hemProbability, 0.635);
      expect(result.decisionStatus, DecisionStatus.undetermined);

      // 2. MODE USER: "Tidak dapat menentukan hasil."
      expect(result.getUserModeHeadline(), 'Tidak dapat menentukan');
      expect(result.getUserModeResult(), 'Tidak dapat menentukan hasil.');
      expect(result.getUserModeResult().contains('%'), isFalse);

      // 3. MODE PENELITIAN: Angka confidence dan probabilitas tetap tersimpan
      expect(result.confidencePercentage2Decimals, '63.50%');
      expect(result.allProbabilityPercentageString, '36.50%');
      expect(result.hemProbabilityPercentageString, '63.50%');
    });

    // =========================================================================
    // UJI ARSITEKTUR KOMPARASI DUA MODEL
    // =========================================================================
    test('Pengujian Arsitektur Komparasi combineModelResults', () {
      final mobileNetRes = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        label: 'ALL',
        confidence: 0.95,
        allProbability: 0.95,
        hemProbability: 0.05,
        inferenceTimeMs: 40,
        preprocessingTimeMs: 14,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );

      final shuffleNetRes = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.shuffleNetV2,
        label: 'ALL',
        confidence: 0.85,
        allProbability: 0.85,
        hemProbability: 0.15,
        inferenceTimeMs: 29,
        preprocessingTimeMs: 14,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );

      final verdict = ModelComparisonVerdict.combineModelResults(
        mobileNetResult: mobileNetRes,
        shuffleNetResult: shuffleNetRes,
      );

      expect(verdict.mobileNetResult.label, 'ALL');
      expect(verdict.shuffleNetResult.label, 'ALL');
      expect(verdict.statusDescription.isNotEmpty, isTrue);
    });

    // =========================================================================
    // STEP 5J — VALIDASI MINIMAL OUTPUT MODEL & THRESHOLD
    // =========================================================================
    test('STEP 5J-1, 3, 5, 6, 8: [0.90, 0.10] -> ALL, conf 0.90, sum 1.00, index 0 ALL, CONFIRMED', () {
      const double allProb = 0.90;
      const double hemProb = 0.10;
      const double confidence = allProb >= hemProb ? allProb : hemProb;
      const String label = allProb >= hemProb ? 'ALL' : 'HEM';
      const double probSum = allProb + hemProb;

      // 1. [0.90, 0.10] -> ALL
      expect(label, 'ALL');
      // 3. [0.90, 0.10] -> confidence 0.90
      expect(confidence, 0.90);
      // 5. 0.90 + 0.10 -> 1.00
      expect((probSum - 1.00).abs() < 1e-6, isTrue);

      final result = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        label: label,
        confidence: confidence,
        allProbability: allProb,
        hemProbability: hemProb,
        inferenceTimeMs: 8,
        preprocessingTimeMs: 14,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );
      // 6. Index 0 tetap ALL
      expect(result.label, 'ALL');
      // 8. Threshold >= 0.90 -> CONFIRMED
      expect(result.decisionStatus, DecisionStatus.confirmed);
    });

    test('STEP 5J-2, 4, 7, 8: [0.10, 0.90] dan [0.20, 0.80] -> HEM, conf 0.80, index 1 HEM, UNCERTAIN', () {
      // 2 & 7: [0.10, 0.90] -> HEM & Index 1 tetap HEM
      const double allProbA = 0.10;
      const double hemProbA = 0.90;
      const String labelA = allProbA >= hemProbA ? 'ALL' : 'HEM';
      expect(labelA, 'HEM');

      // 4. [0.20, 0.80] -> confidence 0.80
      const double allProb = 0.20;
      const double hemProb = 0.80;
      const double confidence = allProb >= hemProb ? allProb : hemProb;
      const String label = allProb >= hemProb ? 'ALL' : 'HEM';

      expect(label, 'HEM');
      expect(confidence, 0.80);

      final result = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        label: label,
        confidence: confidence,
        allProbability: allProb,
        hemProbability: hemProb,
        inferenceTimeMs: 8,
        preprocessingTimeMs: 14,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );
      // 7. Index 1 tetap HEM
      expect(result.label, 'HEM');
      // 8. 0.70 <= conf < 0.90 -> UNCERTAIN
      expect(result.decisionStatus, DecisionStatus.uncertain);
    });

    test('STEP 5J-8c: Threshold < 0.70 -> UNDETERMINED', () {
      const double allProb = 0.45;
      const double hemProb = 0.55;
      const double confidence = allProb >= hemProb ? allProb : hemProb;
      const String label = allProb >= hemProb ? 'ALL' : 'HEM';

      expect(confidence, 0.55);

      final result = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        label: label,
        confidence: confidence,
        allProbability: allProb,
        hemProbability: hemProb,
        inferenceTimeMs: 8,
        preprocessingTimeMs: 14,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );
      // 8. Threshold < 0.70 -> UNDETERMINED
      expect(result.decisionStatus, DecisionStatus.undetermined);
    });
  });
}
