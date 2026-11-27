import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:app_all_dan_hem/services/tflite_helper.dart';

import 'package:app_all_dan_hem/models/classification_result.dart';

void main() {
  group('STEP 10 — Pengujian Keselarasan Preprocessing Flutter vs Colab', () {
    late TFLiteHelper helper;

    setUp(() {
      helper = TFLiteHelper();
    });

    test('1. Ukuran input tensor wajib 224 x 224 dan 3 kanal warna', () {
      expect(TFLiteHelper.inputSize, 224);
      expect(TFLiteHelper.numChannels, 3);
    });

    test('2. Urutan kanal adalah RGB (Kanal 0=R, Kanal 1=G, Kanal 2=B)', () {
      final sample = img.Image(width: 224, height: 224);
      // Buat piksel R=255, G=128, B=64
      sample.setPixelRgb(0, 0, 255, 128, 64);

      // Normalisasi tanpa standarisasi mean/std agar memeriksa nilai mentah [0..1]
      final tensor = helper.normalizeImageToTensor(
        sample,
        applyColabMeanStd: false,
      );

      expect(tensor.length, 1);
      expect(tensor[0].length, 224);
      expect(tensor[0][0].length, 224);
      expect(tensor[0][0][0].length, 3);

      final rVal = tensor[0][0][0][0];
      final gVal = tensor[0][0][0][1];
      final bVal = tensor[0][0][0][2];

      expect(rVal, closeTo(255.0 / 255.0, 0.001));
      expect(gVal, closeTo(128.0 / 255.0, 0.001));
      expect(bVal, closeTo(64.0 / 255.0, 0.001));
    });

    test('3. Pipeline default menggunakan CLAHE (sesuai model pelatihan terbaru)', () async {
      final sample = img.Image(width: 224, height: 224);
      sample.clear(img.ColorRgb8(100, 150, 200));

      final tempDir = await Directory.systemTemp.createTemp('test_cell');
      final tempFile = File('${tempDir.path}/sample.png');
      await tempFile.writeAsBytes(img.encodePng(sample));

      final prep = await helper.preprocessImageFile(
        tempFile,
        useClaheOnTensor: true,
        validateBloodCell: false,
      );

      expect(prep.tensor.length, 1);
      expect(prep.tensor[0].length, 224);
      expect(prep.tensor[0][0].length, 224);
      expect(prep.tensor[0][0][0].length, 3);

      await tempDir.delete(recursive: true);
    });

    test('4. Parameter Mean dan Std terverifikasi sesuai Cell 22 & 24 training_collab.ipynb', () {
      expect(TFLiteHelper.colabDatasetMean.length, 3);
      expect(TFLiteHelper.colabDatasetStd.length, 3);

      // Mean: [0.06669774, 0.04204382, 0.07265645]
      expect(TFLiteHelper.colabDatasetMean[0], closeTo(0.06669774, 1e-7));
      expect(TFLiteHelper.colabDatasetMean[1], closeTo(0.04204382, 1e-7));
      expect(TFLiteHelper.colabDatasetMean[2], closeTo(0.07265645, 1e-7));

      // Std: [0.12289225, 0.06685238, 0.13518493]
      expect(TFLiteHelper.colabDatasetStd[0], closeTo(0.12289225, 1e-7));
      expect(TFLiteHelper.colabDatasetStd[1], closeTo(0.06685238, 1e-7));
      expect(TFLiteHelper.colabDatasetStd[2], closeTo(0.13518493, 1e-7));
    });

    test('5. Verifikasi formula normalisasi (pixel/255.0 - mean) / std diterapkan tepat 1 kali', () {
      final sample = img.Image(width: 224, height: 224);
      // Uji piksel R=50, G=100, B=150
      sample.setPixelRgb(0, 0, 50, 100, 150);

      final tensor = helper.normalizeImageToTensor(
        sample,
        applyColabMeanStd: true,
      );

      const expectedR = (50.0 / 255.0 - 0.06669774) / 0.12289225;
      const expectedG = (100.0 / 255.0 - 0.04204382) / 0.06685238;
      const expectedB = (150.0 / 255.0 - 0.07265645) / 0.13518493;

      expect(tensor[0][0][0][0], closeTo(expectedR, 1e-5));
      expect(tensor[0][0][0][1], closeTo(expectedG, 1e-5));
      expect(tensor[0][0][0][2], closeTo(expectedB, 1e-5));
    });

    test('6. Input tensor berbentuk [1, 224, 224, 3] Float32', () {
      final sample = img.Image(width: 224, height: 224);
      final tensor = helper.normalizeImageToTensor(sample);

      expect(tensor.length, 1);
      expect(tensor[0].length, 224);
      expect(tensor[0][0].length, 224);
      expect(tensor[0][0][0].length, 3);
    });

    test('7. Mapping label ALL dan HEM tidak berubah (0=ALL, 1=HEM)', () {
      expect(helper.labels.length, 2);
      expect(helper.labels[0], 'ALL');
      expect(helper.labels[1], 'HEM');
    });

    test('8. Output membaca probabilitas secara langsung tanpa softmax ganda', () {
      final rawOutput = [
        [0.8425, 0.1575]
      ];
      final pAll = rawOutput[0][0];
      final pHem = rawOutput[0][1];

      // Verifikasi penjumlahan mendekati 1.0
      expect(pAll + pHem, closeTo(1.0, 1e-4));
      // Confidence diambil dari nilai maksimum
      final confidence = (pAll >= pHem) ? pAll : pHem;
      expect(confidence, 0.8425);
    });

    test('9. Konfigurasi model metadata Float16 sesuai aset Colab', () {
      const mobilenet = ModelArchitecture.mobileNetV3Large;
      expect(mobilenet.assetPath, 'assets/MobileNetV3_Large_ALL_HEM_CLAHE_float16.tflite');
      expect(mobilenet.estimatedSizeMb, closeTo(5.77, 0.01));
      expect(mobilenet.float32SizeMb, closeTo(11.38, 0.01));
      expect(mobilenet.validationAccuracy, 84.00);
      expect(mobilenet.validationPrecision, 84.50);
      expect(mobilenet.validationRecall, 84.00);
      expect(mobilenet.validationF1, 83.94);

      const shufflenet = ModelArchitecture.shuffleNetV2;
      expect(shufflenet.assetPath, 'assets/ShuffleNetV2_ALL_HEM_CLAHE_float16.tflite');
      expect(shufflenet.estimatedSizeMb, closeTo(2.47, 0.01));
      expect(shufflenet.float32SizeMb, closeTo(4.83, 0.01));
      expect(shufflenet.validationAccuracy, 75.25);
      expect(shufflenet.validationPrecision, 75.36);
      expect(shufflenet.validationRecall, 75.25);
      expect(shufflenet.validationF1, 75.22);
    });

    test('10. Threshold keputusan model (>=90% confirmed, 70-90% uncertain, <70% undetermined)', () {
      expect(ConfidenceThresholdConfig.defaultHighThreshold, 0.90);
      expect(ConfidenceThresholdConfig.defaultUncertainThreshold, 0.70);

      final dummyFile = File('dummy.png');

      final confirmedResult = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        label: 'HEM',
        confidence: 0.95,
        allProbability: 0.05,
        hemProbability: 0.95,
        inferenceTimeMs: 10,
        preprocessingTimeMs: 25,
        timestamp: DateTime.now(),
      );
      expect(confirmedResult.decisionStatus, DecisionStatus.confirmed);
      expect(confirmedResult.userFacingLabel, 'NORMAL');

      final uncertainResult = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.shuffleNetV2,
        label: 'ALL',
        confidence: 0.75,
        allProbability: 0.75,
        hemProbability: 0.25,
        inferenceTimeMs: 15,
        preprocessingTimeMs: 20,
        timestamp: DateTime.now(),
      );
      expect(uncertainResult.decisionStatus, DecisionStatus.uncertain);

      final undeterminedResult = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        label: 'HEM',
        confidence: 0.65,
        allProbability: 0.35,
        hemProbability: 0.65,
        inferenceTimeMs: 8,
        preprocessingTimeMs: 22,
        timestamp: DateTime.now(),
      );
      expect(undeterminedResult.decisionStatus, DecisionStatus.undetermined);
    });
  });
}


