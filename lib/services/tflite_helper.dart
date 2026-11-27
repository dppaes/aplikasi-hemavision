// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/benchmark_models.dart';
import '../models/classification_result.dart';
import 'performance_service.dart';

/// Exception khusus untuk menangani kegagalan pemuatan model, pre-processing, atau inferensi.
class TFLiteClassificationException implements Exception {
  final String message;
  final Object? originalError;

  const TFLiteClassificationException(this.message, [this.originalError]);

  @override
  String toString() => 'TFLiteClassificationException: $message';
}

/// Kelas pembantu (Service/Helper) untuk mengelola siklus hidup model TensorFlow Lite Float16,
/// pipeline pre-processing citra mikroskopis (Resize Bilinear, CLAHE LAB L-channel, Normalisasi Mean/Std),
/// serta eksekusi inferensi on-device untuk model MobileNetV3-Large dan ShuffleNetV2.
class TFLiteHelper {
  /// Dimensi input wajib sesuai konfigurasi pelatihan model (224x224 piksel RGB)
  static const int inputSize = 224;
  static const int numChannels = 3;

  /// Nilai Mean dan Standard Deviation (Std) per kanal RGB sesuai Cell 22 & 24
  /// notebook pelatihan Google Colab (`training_collab.ipynb`):
  /// Mean: [0.06669774, 0.04204382, 0.07265645]
  /// Std : [0.12289225, 0.06685238, 0.13518493]
  static const List<double> colabDatasetMean = <double>[
    0.06669774,
    0.04204382,
    0.07265645,
  ];
  static const List<double> colabDatasetStd = <double>[
    0.12289225,
    0.06685238,
    0.13518493,
  ];

  /// Menyimpan instance Interpreter untuk masing-masing arsitektur agar bisa digunakan kembali
  /// dan tidak dibuat berulang kali pada setiap kali inferensi.
  final Map<ModelArchitecture, Interpreter> _interpreters = {};

  /// Daftar label kelas yang dimuat dari assets/models/labels.txt
  List<String> _labels = ['ALL', 'HEM'];

  /// Label kelas yang dimuat (Index 0 = ALL, Index 1 = HEM)
  List<String> get labels => List.unmodifiable(_labels);

  /// Status apakah model sudah berhasil dimuat dari assets ke interpreter
  bool isModelLoaded(ModelArchitecture architecture) =>
      _interpreters.containsKey(architecture);

  /// Mengambil instance interpreter aktif jika sudah dimuat
  Interpreter? getInterpreter(ModelArchitecture architecture) =>
      _interpreters[architecture];

  /// Memuat file label dan menginisialisasi Interpreter TFLite untuk arsitektur tertentu.
  /// Menggunakan ekstraksi byte offset (`offsetInBytes`, `lengthInBytes`) ke file sementara
  /// untuk menghindari bug `Interpreter.fromAsset` pada APK Android ketika file `.tflite`
  /// disimpan tanpa kompresi (`noCompress`) di dalam APK.
  Future<void> loadModel(ModelArchitecture architecture) async {
    // Jika interpreter untuk arsitektur ini sudah ada, gunakan kembali
    if (_interpreters.containsKey(architecture)) {
      debugPrint(
          '[TFLiteHelper] Interpreter ${architecture.displayName} sudah siap digunakan (cached).');
      return;
    }

    debugPrint(
        '[TFLiteHelper] [LOAD MODEL]: Memuat ${architecture.displayName}');
    debugPrint('[TFLiteHelper] [TFLITE ASSET]: ${architecture.assetPath}');
    try {
      // 1. Muat daftar label kelas dari assets jika tersedia
      try {
        final rawLabels = await rootBundle.loadString(
          'assets/models/labels.txt',
        );
        final parsed = rawLabels
            .split('\n')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
        if (parsed.length >= 2) {
          _labels = parsed;
        }
      } catch (_) {
        // Gunakan label default ['ALL', 'HEM']
        _labels = ['ALL', 'HEM'];
      }

      // 2. Konfigurasi jumlah thread CPU untuk optimasi inferensi mobile
      final options = InterpreterOptions()..threads = 4;

      // 3. Baca ByteData dari Flutter asset bundle dengan memperhatikan offsetInBytes & lengthInBytes
      final ByteData rawAssetFile = await rootBundle.load(
        architecture.assetPath,
      );
      final Uint8List modelBytes = rawAssetFile.buffer.asUint8List(
        rawAssetFile.offsetInBytes,
        rawAssetFile.lengthInBytes,
      );

      // 4. Salin byte model ke file lokal di direktori sementara aplikasi lalu muat dengan
      // Interpreter.fromFile (cara paling stabil di Android untuk tflite_flutter)
      final File tempModelFile = File(
        '${Directory.systemTemp.path}/${architecture.id}_fp16_v1.tflite',
      );
      if (!await tempModelFile.exists() ||
          await tempModelFile.length() != modelBytes.length) {
        await tempModelFile.writeAsBytes(modelBytes, flush: true);
      }

      Interpreter interpreter;
      try {
        interpreter = Interpreter.fromFile(tempModelFile, options: options);
      } catch (_) {
        try {
          interpreter = Interpreter.fromFile(tempModelFile);
        } catch (_) {
          // Cadangan: muat langsung dari Uint8List yang sudah dipotong tepat sesuai offset
          interpreter = Interpreter.fromBuffer(modelBytes);
        }
      }

      // 5. Validasi integritas ukuran file asset TFLite Float16
      const int expectedMobileNetV3Bytes = 6054632;
      const int expectedShuffleNetV2Bytes = 2595108;
      final int expectedBytes =
          architecture == ModelArchitecture.mobileNetV3Large
              ? expectedMobileNetV3Bytes
              : expectedShuffleNetV2Bytes;
      final bool isSizeMatch = modelBytes.length == expectedBytes;

      debugPrint('''
[TFLITE MODEL VERIFIED]

Architecture : ${architecture.displayName}
Asset        : ${architecture.assetPath}
Expected Size: $expectedBytes bytes
Actual Size  : ${modelBytes.length} bytes
Status       : ${isSizeMatch ? 'MATCH' : 'WARNING'}''');

      // 6. Validasi tensor input dan output interpreter (STEP 5B & 5C)
      final inputTensor = interpreter.getInputTensor(0);
      final outputTensor = interpreter.getOutputTensor(0);
      final inputShape = inputTensor.shape;
      final outputShape = outputTensor.shape;
      final inputType = inputTensor.type;
      final outputType = outputTensor.type;

      final bool isInputShapeValid = inputShape.length == 4 &&
          inputShape[0] == 1 &&
          inputShape[1] == inputSize &&
          inputShape[2] == inputSize &&
          inputShape[3] == numChannels;
      final bool isInputTypeValid = inputType == TensorType.float32;

      if (!isInputShapeValid) {
        throw TFLiteClassificationException(
          'Unexpected TFLite input shape for ${architecture.displayName}. Expected: [1, $inputSize, $inputSize, $numChannels], Actual: $inputShape',
        );
      }
      if (!isInputTypeValid) {
        throw TFLiteClassificationException(
          'Unexpected TFLite input type for ${architecture.displayName}. Expected: FLOAT32, Actual: ${inputType.name.toUpperCase()}',
        );
      }

      final bool isOutputShapeValid =
          outputShape.length == 2 && outputShape[0] == 1 && outputShape[1] == 2;
      final bool isOutputTypeValid = outputType == TensorType.float32;

      if (!isOutputShapeValid) {
        throw TFLiteClassificationException(
          'Unexpected TFLite output shape for ${architecture.displayName}. Expected: [1, 2], Actual: $outputShape',
        );
      }
      if (!isOutputTypeValid) {
        throw TFLiteClassificationException(
          'Unexpected TFLite output type for ${architecture.displayName}. Expected: FLOAT32, Actual: ${outputType.name.toUpperCase()}',
        );
      }

      _interpreters[architecture] = interpreter;

      // Diagnostic logging Android sesuai spesifikasi Step 4 & 5
      debugPrint('''
[TFLITE ANDROID CHECK]
Model: ${architecture.displayName}
Asset: ${architecture.assetPath}
Format: Float16
Input Shape: [${inputShape.join(',')}]
Input Type: ${inputType.name.toUpperCase()}
Output Shape: [${outputShape.join(',')}]
Output Type: ${outputType.name.toUpperCase()}
Interpreter: REAL TFLITE
Fallback: FALSE''');
    } catch (e) {
      debugPrint(
          '[TFLiteHelper] Gagal memuat model ${architecture.displayName}: $e');
      throw TFLiteClassificationException(
        'Gagal memuat model ${architecture.displayName} dari ${architecture.assetPath}: $e',
        e,
      );
    }
  }

  /// Melepaskan instance interpreter dari memori untuk model tertentu (unload model).
  void unloadModel(ModelArchitecture architecture) {
    if (_interpreters.containsKey(architecture)) {
      try {
        _interpreters[architecture]?.close();
      } catch (e) {
        debugPrint(
            '[TFLiteHelper] Peringatan saat menutup interpreter ${architecture.displayName}: $e');
      }
      _interpreters.remove(architecture);
      debugPrint(
          '[TFLiteHelper] [UNLOAD MODEL]: Model ${architecture.displayName} dilepaskan dari memori.');
    }
  }

  /// Memuat kedua model sekaligus (MobileNetV3-Large dan ShuffleNetV2).
  Future<Map<ModelArchitecture, String?>> loadAllModels() async {
    final Map<ModelArchitecture, String?> errors = {};
    for (final arch in ModelArchitecture.values) {
      try {
        await loadModel(arch);
        errors[arch] = null;
      } catch (e) {
        errors[arch] = e.toString();
      }
    }
    return errors;
  }

  // ===========================================================================
  // PIPELINE PRE-PROCESSING CITRA MIKROSKOPIS SESUAI NOTEBOOK PELATIHAN COLAB
  // Alur Pre-processing Inferensi Aktual (100% Selaras Model CLAHE):
  // 1. Bilinear Resizing ke 224×224 piksel RGB (applyResize224x224)
  // 2. applyCLAHE() pada kanal L ruang warna LAB (ClipLimit: 2.0, TileGrid: 8×8)
  // 3. Pixel Scaling [0.0, 1.0] (dibagi 255.0)
  // 4. Standarisasi Mean & Std: (val - mean[c]) / std[c] (applyNormalisasi)
  //    Mean: [0.06614884, 0.04153952, 0.07211903]
  //    Std : [0.12210000, 0.06615113, 0.13435463]
  // 5. Bentuk Tensor 4D: [1, 224, 224, 3] Float32 (NHWC)
  // ===========================================================================

  /// Pipeline lengkap pre-processing citra mikroskopis:
  /// 1. Resize Bilinear ke 224x224 piksel (RGB)
  /// 2. applyCLAHE() (RGB -> LAB -> CLAHE pada kanal L -> LAB -> RGB)
  /// 3. Scaling piksel (/ 255.0 ke Float32 rentang [0, 1])
  /// 4. Normalisasi kanal RGB (val - mean[c]) / std[c]
  List<List<List<List<double>>>> preProcessing(img.Image sourceImage) {
    final resized = staticApplyResize224x224(sourceImage);
    final claheImage = staticApplyCLAHE(resized);
    return staticNormalizeImageToTensor(claheImage, applyColabMeanStd: true);
  }

  /// Tahap 1 / Langkah 1 (applyResize224x224): Mengubah ukuran citra masukan
  /// menjadi 224x224 piksel menggunakan Interpolasi Bilinear.
  img.Image applyResize224x224(img.Image sourceImage) =>
      staticApplyResize224x224(sourceImage);

  /// Implementasi statis pengubahan ukuran citra menjadi 224x224 piksel secara bilinear (aman untuk Isolate).
  static img.Image staticApplyResize224x224(img.Image sourceImage) =>
      staticResizeImageBilinear(sourceImage);

  /// Implementasi dasar pengubahan ukuran citra menjadi 224x224 piksel secara bilinear.
  img.Image resizeImageBilinear(img.Image sourceImage) =>
      staticResizeImageBilinear(sourceImage);

  /// Implementasi statis pengubahan ukuran citra bilinear.
  static img.Image staticResizeImageBilinear(img.Image sourceImage) {
    if (sourceImage.width == inputSize && sourceImage.height == inputSize) {
      return img.Image.from(sourceImage);
    }
    return img.copyResize(
      sourceImage,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.linear,
    );
  }

  /// Tahap 2 (applyCLAHE): Menerapkan Contrast Limited Adaptive Histogram Equalization (CLAHE)
  /// pada kanal Luminance (L) ruang warna LAB sesuai Cell 9 & 12 notebook Google Colab (cv2.COLOR_RGB2LAB):
  /// - clipLimit = 2.0
  /// - tileGridSize = 8x8
  /// Alur: RGB -> LAB -> CLAHE pada kanal L -> LAB -> RGB
  img.Image applyCLAHE(
    img.Image image, {
    int tileGridSize = 8,
    double clipLimitFactor = 2.0,
  }) =>
      staticApplyCLAHE(
        image,
        tileGridSize: tileGridSize,
        clipLimitFactor: clipLimitFactor,
      );

  /// Implementasi statis CLAHE yang aman dipanggil dari Background Isolate / compute().
  static img.Image staticApplyCLAHE(
    img.Image image, {
    int tileGridSize = 8,
    double clipLimitFactor = 2.0,
  }) {
    final int width = image.width;
    final int height = image.height;
    final img.Image result = img.Image.from(image);

    // 1. Konversi RGB ke LAB (Kanal L, A, B skala 8-bit [0..255] standar OpenCV COLOR_RGB2LAB)
    final List<List<int>> labL = List.generate(
      height,
      (_) => List<int>.filled(width, 0),
    );
    final List<List<double>> labA = List.generate(
      height,
      (_) => List<double>.filled(width, 0.0),
    );
    final List<List<double>> labB = List.generate(
      height,
      (_) => List<double>.filled(width, 0.0),
    );

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final pixel = image.getPixel(x, y);
        final double r = pixel.r.toDouble() / 255.0;
        final double g = pixel.g.toDouble() / 255.0;
        final double b = pixel.b.toDouble() / 255.0;

        // RGB -> XYZ (D65 standar OpenCV)
        final double X =
            (0.412453 * r + 0.357580 * g + 0.180423 * b) / 0.950456;
        final double Y =
            (0.212671 * r + 0.715160 * g + 0.072169 * b) / 1.000000;
        final double Z =
            (0.019334 * r + 0.119193 * g + 0.950227 * b) / 1.088754;

        double f(double t) => t > 0.008856
            ? math.pow(t, 1.0 / 3.0).toDouble()
            : (7.787 * t + 16.0 / 116.0);

        final double fx = f(X);
        final double fy = f(Y);
        final double fz = f(Z);

        final double lStar = 116.0 * fy - 16.0;
        final int l8u = ((lStar * 255.0) / 100.0).round().clamp(0, 255);
        final double aStar = 500.0 * (fx - fy);
        final double bStar = 200.0 * (fy - fz);

        labL[y][x] = l8u;
        labA[y][x] = aStar;
        labB[y][x] = bStar;
      }
    }

    // 2. Bagi citra L menjadi grid tile (8x8 tile) dan hitung CDF terpotong (CLAHE)
    final int tilesX = tileGridSize;
    final int tilesY = tileGridSize;
    final double tileWidth = width / tilesX;
    final double tileHeight = height / tilesY;

    final List<List<Uint8List>> tileLuts = List.generate(
      tilesY,
      (_) => List.generate(tilesX, (_) => Uint8List(256)),
    );

    for (int ty = 0; ty < tilesY; ty++) {
      final int startY = (ty * tileHeight).floor();
      final int endY = math.min(height, ((ty + 1) * tileHeight).floor());

      for (int tx = 0; tx < tilesX; tx++) {
        final int startX = (tx * tileWidth).floor();
        final int endX = math.min(width, ((tx + 1) * tileWidth).floor());

        final int tilePixels = (endY - startY) * (endX - startX);
        if (tilePixels <= 0) continue;

        final List<int> hist = List<int>.filled(256, 0);
        for (int y = startY; y < endY; y++) {
          for (int x = startX; x < endX; x++) {
            hist[labL[y][x]]++;
          }
        }

        final int clipLimit = math.max(
          1,
          ((clipLimitFactor * tilePixels) / 256.0).round(),
        );

        int excess = 0;
        for (int i = 0; i < 256; i++) {
          if (hist[i] > clipLimit) {
            excess += (hist[i] - clipLimit);
            hist[i] = clipLimit;
          }
        }

        final int avgIncrease = excess ~/ 256;
        final int remainder = excess % 256;
        for (int i = 0; i < 256; i++) {
          hist[i] += avgIncrease;
          if (i < remainder) {
            hist[i] += 1;
          }
        }

        int cdf = 0;
        for (int i = 0; i < 256; i++) {
          cdf += hist[i];
          final int mapped = ((cdf * 255.0) / tilePixels).round().clamp(0, 255);
          tileLuts[ty][tx][i] = mapped;
        }
      }
    }

    // 3. Interpolasi bilinear antar-pusat tile & rekonstruksi LAB -> RGB
    for (int y = 0; y < height; y++) {
      final double fy = (y / tileHeight) - 0.5;
      final int ty1 = math.max(0, math.min(tilesY - 1, fy.floor()));
      final int ty2 = math.max(0, math.min(tilesY - 1, ty1 + 1));
      final double dy = (fy - ty1.toDouble()).clamp(0.0, 1.0);

      for (int x = 0; x < width; x++) {
        final double fx = (x / tileWidth) - 0.5;
        final int tx1 = math.max(0, math.min(tilesX - 1, fx.floor()));
        final int tx2 = math.max(0, math.min(tilesX - 1, tx1 + 1));
        final double dx = (fx - tx1.toDouble()).clamp(0.0, 1.0);

        final int val = labL[y][x];
        final double lut11 = tileLuts[ty1][tx1][val].toDouble();
        final double lut21 = tileLuts[ty1][tx2][val].toDouble();
        final double lut12 = tileLuts[ty2][tx1][val].toDouble();
        final double lut22 = tileLuts[ty2][tx2][val].toDouble();

        final double top = (1.0 - dx) * lut11 + dx * lut21;
        final double bottom = (1.0 - dx) * lut12 + dx * lut22;
        final int newL8u =
            ((1.0 - dy) * top + dy * bottom).round().clamp(0, 255);

        // LAB -> RGB (Inverse D65)
        final double newLstar = (newL8u * 100.0) / 255.0;
        final double aStar = labA[y][x];
        final double bStar = labB[y][x];

        final double invFy = (newLstar + 16.0) / 116.0;
        final double invFx = aStar / 500.0 + invFy;
        final double invFz = invFy - bStar / 200.0;

        final double fx3 = invFx * invFx * invFx;
        final double fy3 = invFy * invFy * invFy;
        final double fz3 = invFz * invFz * invFz;

        final double xr = fx3 > 0.008856 ? fx3 : (invFx - 16.0 / 116.0) / 7.787;
        final double yr = fy3 > 0.008856 ? fy3 : (invFy - 16.0 / 116.0) / 7.787;
        final double zr = fz3 > 0.008856 ? fz3 : (invFz - 16.0 / 116.0) / 7.787;

        final double X = xr * 0.950456;
        final double Y = yr * 1.000000;
        final double Z = zr * 1.088754;

        final int r = ((3.2404542 * X - 1.5371385 * Y - 0.4985314 * Z) * 255.0)
            .round()
            .clamp(0, 255);
        final int g = ((-0.9692660 * X + 1.8760108 * Y + 0.0415560 * Z) * 255.0)
            .round()
            .clamp(0, 255);
        final int b = ((0.0556434 * X - 0.2040259 * Y + 1.0572252 * Z) * 255.0)
            .round()
            .clamp(0, 255);

        result.setPixelRgb(x, y, r, g, b);
      }
    }

    return result;
  }

  /// Langkah 3 (applyNormalisasi): Normalisasi per kanal (pixel_scaled - mean) / std
  /// menggunakan nilai statistik eksak dataset training:
  /// Mean: [0.066149, 0.041540, 0.072119]
  /// Std : [0.122100, 0.066151, 0.134355]
  List<List<List<List<double>>>> applyNormalisasi(
    img.Image processedImage, {
    bool applyColabMeanStd = true,
  }) =>
      staticNormalizeImageToTensor(processedImage,
          applyColabMeanStd: applyColabMeanStd);

  /// Implementasi statis normalisasi gambar ke tensor 4D Float32 (aman untuk Isolate).
  static List<List<List<List<double>>>> staticNormalizeImageToTensor(
    img.Image processedImage, {
    bool applyColabMeanStd = true,
  }) {
    return List.generate(
      1,
      (_) => List.generate(
        inputSize,
        (y) => List.generate(inputSize, (x) {
          final pixel = processedImage.getPixel(x, y);
          final double r01 = pixel.r.toDouble() / 255.0;
          final double g01 = pixel.g.toDouble() / 255.0;
          final double b01 = pixel.b.toDouble() / 255.0;

          if (!applyColabMeanStd) {
            return <double>[r01, g01, b01];
          }

          // Standarisasi (x - mean) / std Colab dataset
          return <double>[
            (r01 - colabDatasetMean[0]) / colabDatasetStd[0],
            (g01 - colabDatasetMean[1]) / colabDatasetStd[1],
            (b01 - colabDatasetMean[2]) / colabDatasetStd[2],
          ];
        }, growable: false),
        growable: false,
      ),
      growable: false,
    );
  }

  /// Tahap 3: Normalisasi piksel gambar (224x224) (delegasi instance).
  List<List<List<List<double>>>> normalizeImageToTensor(
    img.Image processedImage, {
    bool applyColabMeanStd = true,
  }) =>
      staticNormalizeImageToTensor(processedImage,
          applyColabMeanStd: applyColabMeanStd);

  /// Memvalidasi apakah citra 224x224 yang dimasukkan merupakan citra
  /// mikroskopis sel darah (pewarnaan Wright-Giemsa / C-NMC).
  void validateBloodCellImage(img.Image image) =>
      staticValidateBloodCellImage(image);

  /// Validasi citra sel darah secara statis (aman untuk Isolate).
  static void staticValidateBloodCellImage(img.Image image) {
    final int width = image.width;
    final int height = image.height;
    final int totalPixels = width * height;

    int darkBgCount = 0;
    int borderTotal = 0;
    int borderDarkCount = 0;
    int centerTotal = 0;
    int centerPurpleCount = 0;
    int lightSlideBgCount = 0;
    int purpleStainCount = 0;
    int nonBloodColorCount = 0;

    for (int y = 0; y < height; y++) {
      final bool isBorderY = y < 12 || y >= height - 12;
      final bool isCenterY = y >= 28 && y < height - 28;

      for (int x = 0; x < width; x++) {
        final bool isBorder = isBorderY || x < 12 || x >= width - 12;
        final bool isCenter = isCenterY && x >= 28 && x < width - 28;

        if (isBorder) borderTotal++;
        if (isCenter) centerTotal++;

        final pixel = image.getPixel(x, y);
        final int r = pixel.r.toInt().clamp(0, 255);
        final int g = pixel.g.toInt().clamp(0, 255);
        final int b = pixel.b.toInt().clamp(0, 255);

        final int maxC = math.max(r, math.max(g, b));
        final int minC = math.min(r, math.min(g, b));
        final int luma = ((0.299 * r) + (0.587 * g) + (0.114 * b)).round();

        if (maxC <= 32) {
          darkBgCount++;
          if (isBorder) {
            borderDarkCount++;
          }
          continue;
        }

        if (luma >= 150 && (maxC - minC) <= 55) {
          lightSlideBgCount++;
        }

        final bool isWrightGiemsaPurple = maxC >= 18 &&
            b >= g + 4 &&
            ((r >= g + 2 && b >= (r * 0.48) && r >= (b * 0.35)) ||
                (b >= g + 18 && b >= r && r >= (g * 0.65)));

        if (isWrightGiemsaPurple) {
          purpleStainCount++;
          if (isCenter) {
            centerPurpleCount++;
          }
        }

        final bool isSalmonErythrocyte = luma >= 120 &&
            luma <= 215 &&
            r >= g + 10 &&
            g >= b &&
            (r - b) <= 62;
        final bool isWarmOrGreenNatural = !isSalmonErythrocyte &&
            maxC > 35 &&
            (g > b + 12 || (r > b + 28 && g > b + 8));
        final bool isCyanOrSky = maxC > 35 && (g > r + 15 && b > r + 15);

        if (isWarmOrGreenNatural || isCyanOrSky) {
          nonBloodColorCount++;
        }
      }
    }

    final int foregroundCount = math.max(1, totalPixels - darkBgCount);
    final double darkBgRatio = darkBgCount / totalPixels;
    final double borderDarkRatio = borderDarkCount / math.max(1, borderTotal);
    final double lightSlideBgRatio = lightSlideBgCount / totalPixels;
    final double purpleAmongFgRatio = purpleStainCount / foregroundCount;
    final double nonBloodAmongFgRatio = nonBloodColorCount / foregroundCount;
    final double purpleTotalRatio = purpleStainCount / totalPixels;
    final double nonBloodTotalRatio = nonBloodColorCount / totalPixels;
    final double centerPurpleRatio =
        centerPurpleCount / math.max(1, centerTotal);

    final bool isSegmentedBloodCell = darkBgRatio >= 0.30 &&
        darkBgRatio <= 0.992 &&
        borderDarkRatio >= 0.65 &&
        purpleAmongFgRatio >= 0.38 &&
        nonBloodAmongFgRatio <= 0.22 &&
        centerPurpleRatio >= 0.006;

    final bool isMicroscopeSmearSlide =
        (lightSlideBgRatio + darkBgRatio) >= 0.20 &&
            purpleTotalRatio >= 0.015 &&
            purpleTotalRatio <= 0.70 &&
            nonBloodTotalRatio <= 0.28;

    if (!isSegmentedBloodCell && !isMicroscopeSmearSlide) {
      String rejectionReason;
      if (darkBgRatio > 0.992 || (totalPixels - darkBgCount) < 250) {
        rejectionReason =
            'Citra terlalu gelap atau kosong. Tidak ditemukan morfologi objek sel darah pada bidang pandang.';
      } else if (nonBloodTotalRatio > 0.28 || nonBloodAmongFgRatio > 0.35) {
        rejectionReason =
            'Citra terdeteksi sebagai foto objek umum/bukan sel darah (ditemukan ${(nonBloodTotalRatio * 100).toStringAsFixed(1)}% spektrum warna non-mikroskopis seperti warna kulit, hijau, kuning, atau latar ruangan).';
      } else if (purpleTotalRatio < 0.015 || purpleAmongFgRatio < 0.38) {
        rejectionReason =
            'Tidak ditemukan karakteristik pewarnaan ungu/violet (Wright-Giemsa stain) khas inti sel darah putih pada gambar ini.';
      } else {
        rejectionReason =
            'Distribusi spasial dan latar belakang gambar tidak sesuai dengan struktur citra mikroskopis sel darah (ALL/HEM).';
      }

      throw TFLiteClassificationException(
        'BUKAN_CITRA_SEL_DARAH|$rejectionReason|${(purpleTotalRatio * 100).toStringAsFixed(1)}%|${(nonBloodTotalRatio * 100).toStringAsFixed(1)}%',
      );
    }
  }

  /// Menjalankan alur pre-processing pada file citra dengan mengeksekusi komputasi berat
  /// (dekode, Resize Bilinear, CLAHE LAB L-channel, dan normalisasi Float32) pada Background Isolate:
  /// Input Citra → Resize 224×224 (applyResize224x224) → CLAHE LAB L-channel (applyCLAHE) → Scaling (/255.0) → Normalisasi RGB (applyNormalisasi)
  Future<
      ({
        List<List<List<List<double>>>> tensor,
        img.Image processedImage,
        int elapsedMs,
      })> preprocessImageFile(
    File imageFile, {
    bool useClaheOnTensor = true,
    bool applyColabMeanStd = true,
    bool validateBloodCell = true,
  }) async {
    final Stopwatch prepTimer = Stopwatch()..start();

    if (!await imageFile.exists()) {
      throw const TFLiteClassificationException(
        'File gambar tidak ditemukan di penyimpanan lokal.',
      );
    }

    final Uint8List bytes = await imageFile.readAsBytes();

    final params = _PreprocessWorkerParams(
      imageBytes: bytes,
      useClaheOnTensor: useClaheOnTensor,
      applyColabMeanStd: applyColabMeanStd,
      validateBloodCell: validateBloodCell,
    );

    _PreprocessWorkerResult workerResult;
    try {
      // Jalankan seluruh pemrosesan piksel berat di Background Isolate agar UI tidak lag
      workerResult = await compute(_preprocessWorkerIsolate, params);
    } catch (_) {
      // Fallback synchronous jika compute() tidak didukung pada environment pengujian tertentu
      workerResult = _preprocessWorkerIsolate(params);
    }

    prepTimer.stop();
    return (
      tensor: workerResult.tensor,
      processedImage: workerResult.processedImage,
      elapsedMs: prepTimer.elapsedMilliseconds,
    );
  }

  // ===========================================================================
  // EKSEKUSI INFERENSI MODEL TENSORFLOW LITE FLOAT16
  // ===========================================================================

  /// Menjalankan klasifikasi citra menggunakan arsitektur model TFLite Float16 yang dipilih.
  /// Mengukur waktu komputasi inferensi aktual (Inference Latency) menggunakan Stopwatch.
  Future<ClassificationResult> classifyImage({
    required File imageFile,
    required ModelArchitecture architecture,
    bool allowSimulationFallback = false,
  }) async {
    debugPrint('[TFLiteHelper] [MODEL AKTIF]: ${architecture.displayName}');
    debugPrint('[TFLiteHelper] [TFLITE ASSET]: ${architecture.assetPath}');

    // 1. Preprocessing citra (Resize 224x224 Bilinear -> CLAHE L-Channel -> Scaling /255.0 -> Normalisasi Mean/Std)
    final prepData = await preprocessImageFile(
      imageFile,
      useClaheOnTensor: true,
      applyColabMeanStd: true,
    );

    final bool canFallback = allowSimulationFallback && !Platform.isAndroid;

    // 2. Pastikan model telah dimuat (menggunakan instance yang sudah ada di memori)
    if (!isModelLoaded(architecture)) {
      try {
        await loadModel(architecture);
      } catch (e) {
        if (!canFallback) {
          rethrow;
        }
        return _runDeterministicFallback(
          imageFile: imageFile,
          architecture: architecture,
          processedImage: prepData.processedImage,
          preprocessingTimeMs: prepData.elapsedMs,
        );
      }
    }

    final Interpreter interpreter = _interpreters[architecture]!;

    try {
      // 3. Validasi bentuk tensor input dan output model TFLite
      final inputTensor = interpreter.getInputTensor(0);
      final outputTensor = interpreter.getOutputTensor(0);
      final inputShape = inputTensor.shape;
      final outputShape = outputTensor.shape;
      final inputType = inputTensor.type;
      final outputType = outputTensor.type;

      final bool isInputShapeValid = inputShape.length == 4 &&
          inputShape[0] == 1 &&
          inputShape[1] == inputSize &&
          inputShape[2] == inputSize &&
          inputShape[3] == numChannels;
      final bool isInputTypeValid = inputType == TensorType.float32;

      if (!isInputShapeValid) {
        throw TFLiteClassificationException(
          'Unexpected TFLite input shape for ${architecture.displayName}. Expected: [1, $inputSize, $inputSize, $numChannels], Actual: $inputShape',
        );
      }
      if (!isInputTypeValid) {
        throw TFLiteClassificationException(
          'Unexpected TFLite input type for ${architecture.displayName}. Expected: FLOAT32, Actual: ${inputType.name.toUpperCase()}',
        );
      }

      final bool isOutputShapeValid =
          outputShape.length == 2 && outputShape[0] == 1 && outputShape[1] == 2;
      final bool isOutputTypeValid = outputType == TensorType.float32;

      if (!isOutputShapeValid) {
        throw TFLiteClassificationException(
          'Unexpected TFLite output shape for ${architecture.displayName}. Expected: [1, 2], Actual: $outputShape',
        );
      }
      if (!isOutputTypeValid) {
        throw TFLiteClassificationException(
          'Unexpected TFLite output type for ${architecture.displayName}. Expected: FLOAT32, Actual: ${outputType.name.toUpperCase()}',
        );
      }

      // Siapkan buffer output berukuran [1, 2] (Float32)
      final List<List<double>> outputBuffer = List.generate(
        1,
        (_) => List<double>.filled(2, 0.0),
      );

      // 4. Ukur Waktu Inferensi TFLite Aktual (Mulai Stopwatch tepat sebelum invoke)
      final Stopwatch inferenceStopwatch = Stopwatch()..start();

      // Eksekusi inferensi on-device
      interpreter.run(prepData.tensor, outputBuffer);

      // Hentikan Stopwatch segera setelah inferensi selesai
      inferenceStopwatch.stop();
      final double inferenceTimeMsDouble =
          inferenceStopwatch.elapsedMicroseconds / 1000.0;
      final int actualInferenceTimeMs = math.max(
        1,
        inferenceTimeMsDouble.round(),
      );

      // 5. Ekstraksi probabilitas kelas ALL dan HEM (STEP 5A)
      // Output model Float16 SUDAH melalui Softmax di dalam grafik TFLite.
      // Dilarang melakukan Softmax atau Sigmoid ulang!
      final double allProb =
          (outputBuffer[0][0] as num).toDouble().clamp(0.0, 1.0);
      final double hemProb =
          (outputBuffer[0][1] as num).toDouble().clamp(0.0, 1.0);

      // Sesuaikan jika urutan labels.txt terbalik (misal HEM pada index 0)
      double mappedAllProb = allProb;
      double mappedHemProb = hemProb;
      if (_labels.isNotEmpty && _labels[0].toUpperCase() == 'HEM') {
        mappedAllProb = hemProb;
        mappedHemProb = allProb;
      }

      // Validasi jumlah probabilitas (STEP 5D)
      final double probabilitySum = mappedAllProb + mappedHemProb;
      const double tolerance = 0.01;
      if ((probabilitySum - 1.0).abs() > tolerance) {
        debugPrint(
          '[TFLITE WARNING] Probability sum abnormal: ${probabilitySum.toStringAsFixed(6)} (expected ~1.0)',
        );
      }

      // Tentukan label prediksi dan confidence (STEP 5A)
      final double confidenceScore = math.max(mappedAllProb, mappedHemProb);
      final String predictedLabel =
          mappedAllProb >= mappedHemProb ? 'ALL' : 'HEM';

      // Diagnostic Logging (STEP 5E & STEP 6)
      debugPrint('''
============================================================
[TFLITE DIAGNOSTIC]
============================================================
Model              : ${architecture.displayName}
Input Shape        : [${inputShape.join(', ')}]
Input Type         : ${inputType.name.toUpperCase()}
Output Shape       : [${outputShape.join(', ')}]
Output Type        : ${outputType.name.toUpperCase()}
P(ALL)             : ${mappedAllProb.toStringAsFixed(6)}
P(HEM)             : ${mappedHemProb.toStringAsFixed(6)}
Probability Sum    : ${probabilitySum.toStringAsFixed(6)}
Predicted Label    : $predictedLabel
Confidence         : ${confidenceScore.toStringAsFixed(6)}
Preprocessing Time : ${prepData.elapsedMs} ms
Inference Time     : $actualInferenceTimeMs ms
Fallback           : false
============================================================

[MODEL]
Architecture: ${architecture.displayName}
Asset: ${architecture.assetPath}
Input shape: [${inputShape.join(', ')}]
Input type: ${inputType.name.toUpperCase()}
Output shape: [${outputShape.join(', ')}]
Output type: ${outputType.name.toUpperCase()}

[PREPROCESSING]
Image: ${imageFile.path.split(Platform.pathSeparator).last}
Resize: 224x224 Bilinear
CLAHE: Aktif Penuh (LAB L-channel, Clip Limit 2.0, Grid 8x8)
Normalization: Mean=[${colabDatasetMean.map((v) => v.toStringAsFixed(6)).join(', ')}], Std=[${colabDatasetStd.map((v) => v.toStringAsFixed(6)).join(', ')}]
Preprocessing latency: ${prepData.elapsedMs} ms

[INFERENCE]
ALL probability: ${mappedAllProb.toStringAsFixed(6)}
HEM probability: ${mappedHemProb.toStringAsFixed(6)}
Confidence: ${confidenceScore.toStringAsFixed(6)}
Predicted class: $predictedLabel
Inference latency: $actualInferenceTimeMs ms
Fallback: false''');

      // 6. Logika Keputusan berbasis Ambang Batas (ConfidenceThresholdConfig)
      final DecisionStatus decisionStatus;
      final String displayPrediction;
      final String decisionMessage;
      final String decisionNote;

      final double highThreshold =
          ConfidenceThresholdConfig.getHighThreshold(architecture);
      final double uncertainThreshold =
          ConfidenceThresholdConfig.getUncertainThreshold(architecture);

      if (confidenceScore >= highThreshold) {
        decisionStatus = DecisionStatus.confirmed;
        displayPrediction = predictedLabel;
        decisionMessage = 'Hasil terdeteksi sebagai $predictedLabel.';
        decisionNote = 'Hasil terdeteksi definitif.';
      } else if (confidenceScore >= uncertainThreshold) {
        decisionStatus = DecisionStatus.uncertain;
        displayPrediction = 'Kemungkinan $predictedLabel';
        decisionMessage =
            'Kemungkinan $predictedLabel, untuk kepastian silakan konsultasi ke dokter ahli.';
        decisionNote = 'Untuk kepastian silakan konsultasi ke dokter ahli.';
      } else {
        decisionStatus = DecisionStatus.undetermined;
        displayPrediction = 'Tidak dapat menentukan';
        decisionMessage = 'Aplikasi tidak dapat menentukan hasil klasifikasi.';
        decisionNote = 'Tidak dapat menentukan.';
      }

      return ClassificationResult(
        imageFile: imageFile,
        architecture: architecture,
        label: predictedLabel,
        confidence: confidenceScore,
        allProbability: mappedAllProb,
        hemProbability: mappedHemProb,
        inferenceTimeMs: actualInferenceTimeMs,
        preprocessingTimeMs: prepData.elapsedMs,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
        decisionStatus: decisionStatus,
        displayPrediction: displayPrediction,
        decisionMessage: decisionMessage,
        decisionNote: decisionNote,
      );
    } catch (e) {
      throw TFLiteClassificationException(
        'Terjadi kesalahan saat menjalankan inferensi pada model ${architecture.displayName}: $e',
        e,
      );
    }
  }

  /// Melakukan benchmark performa on-device independen untuk satu model arsitektur tertentu.
  /// Pengukuran meliputi:
  /// - Unload model lain agar pengukuran berjalan terpisah (tidak simultan).
  /// - Catat ProcessInfo.currentRss / (1024 * 1024) sebelum loadModel, sesudah loadModel, dan sesudah selesai inferensi.
  /// - Ukur waktu preprocessImageFile(imageFile, validateBloodCell: false) sebanyak 10 kali (rata-rata ± simpangan baku dalam ms).
  /// - Jalankan interpreter.run(tensor, outputBuffer) sebanyak warmupRuns (10x) tanpa dicatat.
  /// - Ukur sebanyak measureRuns (50x) memakai Stopwatch (elapsedMicroseconds / 1000.0).
  /// - Hitung rata-rata, simpangan baku, median (P50), P90, min, dan max dalam ms, lalu cetak hasilnya dengan print(...).
  Future<String> runBenchmarkSingleModel({
    required File imageFile,
    required ModelArchitecture architecture,
    int warmupRuns = 10,
    int measureRuns = 50,
  }) async {
    try {
      print('''
======================================================================
[BENCHMARK ON-DEVICE: ${architecture.displayName}]
======================================================================''');

      // 1. Unload model lain agar pengukuran berjalan terpisah (tidak simultan)
      final otherArch = architecture == ModelArchitecture.mobileNetV3Large
          ? ModelArchitecture.shuffleNetV2
          : ModelArchitecture.mobileNetV3Large;
      unloadModel(otherArch);

      // Catat RAM RSS sebelum loadModel
      final double rssBeforeLoadMb = ProcessInfo.currentRss / (1024.0 * 1024.0);

      // Muat model target secara normal jika belum dimuat
      if (!isModelLoaded(architecture)) {
        await loadModel(architecture);
      }

      // Catat RAM RSS sesudah loadModel
      final double rssAfterLoadMb = ProcessInfo.currentRss / (1024.0 * 1024.0);

      final interpreter = getInterpreter(architecture);
      if (interpreter == null) {
        final String errMsg =
            '[BENCHMARK ERROR] Interpreter ${architecture.displayName} tidak tersedia setelah pemuatan.';
        print(errMsg);
        return errMsg;
      }

      // 2. Ukur waktu preprocessImageFile(imageFile, validateBloodCell: false) sebanyak 10 kali
      // Berjalan di Background Isolate via compute() dengan jeda 50ms agar GC bekerja dan UI tidak freeze
      const int prepRuns = 10;
      final List<double> prepTimesMs = [];
      dynamic lastPrepData;

      for (int i = 0; i < prepRuns; i++) {
        final Stopwatch prepSw = Stopwatch()..start();
        final prep = await preprocessImageFile(
          imageFile,
          validateBloodCell: false,
        );
        prepSw.stop();
        prepTimesMs.add(prepSw.elapsedMicroseconds / 1000.0);
        lastPrepData = prep;
        // Jeda 50ms antar pre-processing agar Garbage Collector membersihkan memori dan UI tidak freeze
        await Future.delayed(const Duration(milliseconds: 50));
      }

      final double prepMean =
          prepTimesMs.reduce((a, b) => a + b) / prepTimesMs.length;
      final double prepVariance = prepTimesMs.length > 1
          ? prepTimesMs.fold<double>(
                  0.0, (prev, val) => prev + math.pow(val - prepMean, 2)) /
              (prepTimesMs.length - 1)
          : 0.0;
      final double prepStd = math.sqrt(prepVariance);

      // 3. Jalankan interpreter.run(tensor, outputBuffer) sebanyak warmupRuns (10x) tanpa dicatat
      final tensor = lastPrepData.tensor;
      final List<List<double>> outputBuffer = List.generate(
        1,
        (_) => List<double>.filled(2, 0.0),
      );

      for (int i = 0; i < warmupRuns; i++) {
        interpreter.run(tensor, outputBuffer);
        // Jeda 30ms di SETIAP iterasi warm-up agar UI thread tetap merender frame mulus
        await Future.delayed(const Duration(milliseconds: 30));
      }

      // 4. Ukur sebanyak measureRuns (50x) memakai Stopwatch (elapsedMicroseconds / 1000.0)
      final List<double> latenciesMs = [];
      for (int i = 0; i < measureRuns; i++) {
        final Stopwatch inferSw = Stopwatch()..start();
        interpreter.run(tensor, outputBuffer);
        inferSw.stop();
        latenciesMs.add(inferSw.elapsedMicroseconds / 1000.0);

        // Jeda 30ms di SETIAP iterasi (di luar Stopwatch) agar UI engine merender frame 60 FPS tanpa lag
        await Future.delayed(const Duration(milliseconds: 30));
      }

      // Catat RSS sesudah selesai inferensi
      final double rssAfterInferenceMb =
          ProcessInfo.currentRss / (1024.0 * 1024.0);

      // 5. Hitung rata-rata, simpangan baku, median (P50), P90, min, dan max dalam ms
      final sortedLatencies = List<double>.from(latenciesMs)..sort();
      final double minMs = sortedLatencies.first;
      final double maxMs = sortedLatencies.last;
      final double meanMs =
          latenciesMs.reduce((a, b) => a + b) / latenciesMs.length;
      final double varianceMs = latenciesMs.length > 1
          ? latenciesMs.fold<double>(
                  0.0, (prev, val) => prev + math.pow(val - meanMs, 2)) /
              (latenciesMs.length - 1)
          : 0.0;
      final double stdMs = math.sqrt(varianceMs);

      double getPercentile(List<double> sorted, double p) {
        if (sorted.isEmpty) return 0.0;
        final double idx = (p / 100.0) * (sorted.length - 1);
        final int lower = idx.floor();
        final int upper = idx.ceil();
        final double weight = idx - lower;
        return sorted[lower] * (1.0 - weight) + sorted[upper] * weight;
      }

      final double p50Ms = getPercentile(sortedLatencies, 50.0);
      final double p90Ms = getPercentile(sortedLatencies, 90.0);

      final String divider = '=' * (16 + architecture.displayName.length);
      final String summary = '''
===== BENCHMARK ${architecture.displayName} =====
Warm-up (abaikan) : $warmupRuns kali
Jumlah inferensi  : $measureRuns kali
Rata-rata infer   : ${meanMs.toStringAsFixed(2)} ms
Minimum           : ${minMs.toStringAsFixed(2)} ms
Maksimum          : ${maxMs.toStringAsFixed(2)} ms
Median (P50)      : ${p50Ms.toStringAsFixed(2)} ms
Standar deviasi   : ${stdMs.toStringAsFixed(2)} ms
Pre-processing    : ${prepMean.toStringAsFixed(2)} ms ($prepRuns kali)
$divider''';

      // Cetak ringkasan benchmark dan metrik RSS/P90 lengkap dengan print(...) agar tetap tampil di mode flutter run --profile
      print(summary);
      print('''
[BENCHMARK RSS & LATENSI: ${architecture.displayName}]
Pre-processing (10x) : ${prepMean.toStringAsFixed(2)} ± ${prepStd.toStringAsFixed(2)} ms
P50 (Median)         : ${p50Ms.toStringAsFixed(2)} ms
P90 Latensi          : ${p90Ms.toStringAsFixed(2)} ms
RAM RSS Sebelum Load : ${rssBeforeLoadMb.toStringAsFixed(2)} MB
RAM RSS Sesudah Load : ${rssAfterLoadMb.toStringAsFixed(2)} MB
RAM RSS Pasca Infer  : ${rssAfterInferenceMb.toStringAsFixed(2)} MB''');

      return summary;
    } catch (e, stack) {
      final String errMsg = '''
======================================================================
[ERROR BENCHMARK: ${architecture.displayName}]
======================================================================
Terjadi kesalahan saat benchmark: $e
Detail Stack Trace:
$stack
======================================================================''';
      print(errMsg);
      return errMsg;
    }
  }

  /// Ringkasan teks hasil benchmark terakhir
  String? _lastBenchmarkReport;

  /// Mengambil teks hasil benchmark terakhir kedua model
  String? get lastBenchmarkReport => _lastBenchmarkReport;

  /// Mengatur atau memperbarui teks ringkasan hasil benchmark
  void setLastBenchmarkReport(String? report) {
    _lastBenchmarkReport = report;
  }

  /// Laporan pengujian komparasi multi-sesi (10 sesi x 50 run) kedua model untuk skripsi
  DualModelBenchmarkReport? _lastDualBenchmarkReport;
  DualModelBenchmarkReport? get lastDualBenchmarkReport =>
      _lastDualBenchmarkReport;

  /// Laporan pengujian multi-sesi model tunggal terakhir
  ModelBenchmarkReport? _lastSingleModelReport;
  ModelBenchmarkReport? get lastSingleModelReport => _lastSingleModelReport;

  /// Menjalankan pengujian performa multi-sesi independen (10 sesi x 10 inferensi + 10 warm-up)
  /// sesuai metodologi penelitian skripsi.
  /// Memastikan model diisolasi penuh di memori (unload model lain sebelum pengujian).
  Future<ModelBenchmarkReport> runMultiSessionBenchmarkSingleModel({
    required File imageFile,
    required ModelArchitecture architecture,
    int sessionCount = 10,
    int warmupRuns = 10,
    int inferenceRuns = 10,
    void Function(String statusMessage, double progressFraction)? onProgress,
  }) async {
    try {
      print('''
======================================================================
[BENCHMARK MULTI-SESI SKRIPSI: ${architecture.displayName}]
Sesi: $sessionCount | Warm-up: $warmupRuns x | Inferensi: $inferenceRuns x / sesi
======================================================================''');

      // 1. Lepaskan model lain dan model target agar bersih dari memori
      final otherArch = architecture == ModelArchitecture.mobileNetV3Large
          ? ModelArchitecture.shuffleNetV2
          : ModelArchitecture.mobileNetV3Large;
      unloadModel(otherArch);
      unloadModel(architecture);
      await Future.delayed(const Duration(milliseconds: 250));

      // 2. Muat model target secara terisolasi
      onProgress?.call('Memuat model ${architecture.displayName}...', 0.0);
      await loadModel(architecture);
      final interpreter = getInterpreter(architecture);
      if (interpreter == null) {
        throw TFLiteClassificationException(
          'Gagal memuat interpreter ${architecture.displayName} untuk benchmark.',
        );
      }

      final List<BenchmarkSessionResult> sessions = [];

      // Lakukan N sesi pengujian
      for (int s = 1; s <= sessionCount; s++) {
        final double sessionBaseProgress = (s - 1) / sessionCount;
        onProgress?.call(
          '${architecture.displayName} - Sesi $s/$sessionCount: Pre-processing...',
          sessionBaseProgress + (0.1 / sessionCount),
        );

        // Pre-processing citra uji untuk sesi ini di Background Isolate
        final Stopwatch prepSw = Stopwatch()..start();
        final prepData = await preprocessImageFile(
          imageFile,
          validateBloodCell: false,
        );
        prepSw.stop();
        final double prepLatencyMs = prepSw.elapsedMicroseconds / 1000.0;
        await Future.delayed(const Duration(milliseconds: 20));

        final tensor = prepData.tensor;
        final List<List<double>> outputBuffer = List.generate(
          1,
          (_) => List<double>.filled(2, 0.0),
        );

        // Warm-up 10 kali (tidak dicatat ke statistik inferensi)
        onProgress?.call(
          '${architecture.displayName} - Sesi $s/$sessionCount: Warm-up ($warmupRuns kali)...',
          sessionBaseProgress + (0.3 / sessionCount),
        );
        for (int w = 0; w < warmupRuns; w++) {
          interpreter.run(tensor, outputBuffer);
          // Yield 30ms di luar stopwatch agar UI thread tetap responsif dan lancar
          await Future.delayed(const Duration(milliseconds: 30));
        }

        // Ambil snapshot awal sebelum pengujian inferensi
        final PerformanceSnapshot startSnapshot =
            await PerformanceService.getSnapshot();
        final Stopwatch benchWallTimer = Stopwatch()..start();
        final List<double> sessionLatencies = [];

        onProgress?.call(
          '${architecture.displayName} - Sesi $s/$sessionCount: Mengukur Inferensi ($inferenceRuns kali)...',
          sessionBaseProgress + (0.6 / sessionCount),
        );

        // Inferensi terukur dengan yield frame-pacing (30ms)
        for (int i = 0; i < inferenceRuns; i++) {
          final Stopwatch inferSw = Stopwatch()..start();
          interpreter.run(tensor, outputBuffer);
          inferSw.stop();
          sessionLatencies.add(inferSw.elapsedMicroseconds / 1000.0);

          // Yield delay 30ms di luar Stopwatch agar Flutter engine merender frame 60 FPS tanpa lag
          await Future.delayed(const Duration(milliseconds: 30));
        }

        benchWallTimer.stop();
        final PerformanceSnapshot endSnapshot =
            await PerformanceService.getSnapshot();

        // Hitung metrik CPU
        final CpuUsageResult cpuResult = PerformanceService.calculateCpuUsage(
          startSnapshot: startSnapshot,
          endSnapshot: endSnapshot,
          wallClockElapsedMs: benchWallTimer.elapsedMilliseconds,
        );

        // Hitung statistik inferensi sesi ini
        final double inferMean =
            PerformanceService.calculateSampleMean(sessionLatencies);
        final double inferStd =
            PerformanceService.calculateSampleStd(sessionLatencies, inferMean);
        final sortedLatencies = List<double>.from(sessionLatencies)..sort();
        final double inferMin = sortedLatencies.first;
        final double inferMax = sortedLatencies.last;

        double getP50(List<double> sorted) {
          if (sorted.isEmpty) return 0.0;
          final double idx = 0.5 * (sorted.length - 1);
          final int lower = idx.floor();
          final int upper = idx.ceil();
          final double weight = idx - lower;
          return sorted[lower] * (1.0 - weight) + sorted[upper] * weight;
        }

        final double inferMedian = getP50(sortedLatencies);

        final sessionResult = BenchmarkSessionResult(
          model: architecture,
          sessionIndex: s,
          warmupRuns: warmupRuns,
          inferenceRuns: inferenceRuns,
          preprocessingLatencyMs: prepLatencyMs,
          inferenceLatenciesMs: sessionLatencies,
          inferenceMeanMs: inferMean,
          inferenceStdMs: inferStd,
          inferenceMinMs: inferMin,
          inferenceMaxMs: inferMax,
          inferenceMedianMs: inferMedian,
          cpuPercentTotal: cpuResult.cpuPercentTotal,
          cpuPercentCoreEq: cpuResult.cpuPercentCoreEq,
          ramPssMb: endSnapshot.totalPssMb,
          ramRssMb: endSnapshot.totalRssMb,
          deviceModel: endSnapshot.deviceModel,
          cpuCores: endSnapshot.cpuCores,
          timestamp: DateTime.now(),
        );

        sessions.add(sessionResult);

        // Jeda antarsesi (500 ms) agar kondisi termal/governor perangkat stabil
        if (s < sessionCount) {
          onProgress?.call(
            '${architecture.displayName} - Sesi $s selesai. Pendinginan antarsesi (500 ms)...',
            sessionBaseProgress + (0.95 / sessionCount),
          );
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }

      final ModelBenchmarkReport report = ModelBenchmarkReport.fromSessions(
        model: architecture,
        sessions: sessions,
      );

      _lastSingleModelReport = report;
      _lastBenchmarkReport = report.toFormattedSummaryText();

      // Lepaskan model target setelah benchmark tuntas agar memori bersih
      unloadModel(architecture);

      onProgress?.call('Benchmark ${architecture.displayName} tuntas!', 1.0);
      print(report.toFormattedSummaryText());
      return report;
    } catch (e, stack) {
      debugPrint('[TFLiteHelper] Error multi-session benchmark: $e\n$stack');
      rethrow;
    }
  }

  /// Menjalankan pengujian multi-sesi untuk kedua model secara bergantian
  /// dengan isolasi total antar model (MobileNetV3 -> Unload -> ShuffleNetV2 -> Unload).
  Future<DualModelBenchmarkReport> runMultiSessionDualModelBenchmark({
    required File imageFile,
    int sessionCount = 10,
    int warmupRuns = 10,
    int inferenceRuns = 10,
    void Function(String statusMessage, double progressFraction)? onProgress,
  }) async {
    onProgress?.call(
      'Memulai komparasi dua model (MobileNetV3 & ShuffleNetV2)...',
      0.0,
    );

    // 1. Uji MobileNetV3-Large (10 sesi)
    final mnetReport = await runMultiSessionBenchmarkSingleModel(
      imageFile: imageFile,
      architecture: ModelArchitecture.mobileNetV3Large,
      sessionCount: sessionCount,
      warmupRuns: warmupRuns,
      inferenceRuns: inferenceRuns,
      onProgress: (status, fraction) {
        onProgress?.call('[1/2] $status', fraction * 0.48);
      },
    );

    // Jeda pendinginan antarmodel (1,5 detik)
    onProgress?.call('Pendinginan antarmodel (1,5 detik)...', 0.50);
    await Future.delayed(const Duration(milliseconds: 1500));

    // 2. Uji ShuffleNetV2 (10 sesi)
    final shuffleReport = await runMultiSessionBenchmarkSingleModel(
      imageFile: imageFile,
      architecture: ModelArchitecture.shuffleNetV2,
      sessionCount: sessionCount,
      warmupRuns: warmupRuns,
      inferenceRuns: inferenceRuns,
      onProgress: (status, fraction) {
        onProgress?.call('[2/2] $status', 0.50 + (fraction * 0.48));
      },
    );

    final dualReport = DualModelBenchmarkReport(
      mobileNetReport: mnetReport,
      shuffleNetReport: shuffleReport,
      timestamp: DateTime.now(),
    );

    _lastDualBenchmarkReport = dualReport;
    _lastBenchmarkReport = dualReport.toComparisonTableText();
    onProgress?.call('Seluruh pengujian komparasi skripsi selesai!', 1.0);
    print(dualReport.toComparisonTableText());

    return dualReport;
  }

  /// Menjalankan kedua model (MobileNetV3-Large dan ShuffleNetV2) secara berurutan
  /// pada tensor pre-processing yang sama untuk komparasi kinerja yang adil (fair comparison).
  /// Di awal method ini, dijalankan benchmark berurutan untuk pengambilan data on-device Realme 7.
  Future<Map<ModelArchitecture, ClassificationResult>> classifyDualModels({
    required File imageFile,
    bool allowSimulationFallback = false,
  }) async {
    // Jalankan benchmark single model berurutan untuk MobileNetV3-Large lalu ShuffleNetV2
    try {
      final String mnetBench = await runBenchmarkSingleModel(
        imageFile: imageFile,
        architecture: ModelArchitecture.mobileNetV3Large,
        warmupRuns: 10,
        measureRuns: 50,
      );
      // Pendinginan antarmodel 500ms agar CPU dan GC stabil sebelum model kedua dimuat
      await Future.delayed(const Duration(milliseconds: 500));
      final String shuffleBench = await runBenchmarkSingleModel(
        imageFile: imageFile,
        architecture: ModelArchitecture.shuffleNetV2,
        warmupRuns: 10,
        measureRuns: 50,
      );
      _lastBenchmarkReport = '$mnetBench\n\n$shuffleBench';
    } catch (e) {
      debugPrint(
          '[TFLiteHelper] Benchmark on-device pada classifyDualModels gagal: $e');
    }

    final Map<ModelArchitecture, ClassificationResult> results = {};
    for (final arch in ModelArchitecture.values) {
      results[arch] = await classifyImage(
        imageFile: imageFile,
        architecture: arch,
        allowSimulationFallback: allowSimulationFallback,
      );
    }
    return results;
  }

  /// Mode simulasi fallback deterministik apabila interpreter gagal dimuat pada lingkungan non-Android (misal: widget test).
  Future<ClassificationResult> _runDeterministicFallback({
    required File imageFile,
    required ModelArchitecture architecture,
    required img.Image processedImage,
    required int preprocessingTimeMs,
  }) async {
    final Stopwatch simTimer = Stopwatch()..start();

    // Hitung rasio keunguan/kebiruan inti sel (Wright-Giemsa stain) pada citra hasil pre-processing
    double purpleNucleusScore = 0;
    for (int y = 0; y < processedImage.height; y += 2) {
      for (int x = 0; x < processedImage.width; x += 2) {
        final p = processedImage.getPixel(x, y);
        final double r = p.r / 255.0;
        final double g = p.g / 255.0;
        final double b = p.b / 255.0;
        if (b > g && r > g * 0.85 && (r + g + b) < 2.2) {
          purpleNucleusScore += (b - g);
        }
      }
    }

    final int sampleCount =
        (processedImage.width ~/ 2) * (processedImage.height ~/ 2);
    final double normalizedScore =
        (purpleNucleusScore / math.max(1, sampleCount)) * 8.5;

    final double archOffset =
        architecture == ModelArchitecture.mobileNetV3Large ? 0.015 : -0.008;
    final double rawAllProb = (0.18 + normalizedScore + archOffset).clamp(
      0.04,
      0.985,
    );
    final double allProb = rawAllProb;
    final double hemProb = (1.0 - allProb).clamp(0.015, 0.96);

    simTimer.stop();
    final int simulatedLatency =
        architecture.defaultLatencyMs + (simTimer.elapsedMilliseconds % 7);

    final bool isAll = allProb >= hemProb;
    final String predictedLabel = isAll ? 'ALL' : 'HEM';
    final double confidenceScore = isAll ? allProb : hemProb;

    final DecisionStatus decisionStatus;
    final String displayPrediction;
    final String decisionMessage;
    final String decisionNote;

    final double highThreshold =
        ConfidenceThresholdConfig.getHighThreshold(architecture);
    final double uncertainThreshold =
        ConfidenceThresholdConfig.getUncertainThreshold(architecture);

    if (confidenceScore >= highThreshold) {
      decisionStatus = DecisionStatus.confirmed;
      displayPrediction = predictedLabel;
      decisionMessage = 'Hasil terdeteksi sebagai $predictedLabel.';
      decisionNote = 'Hasil terdeteksi definitif.';
    } else if (confidenceScore >= uncertainThreshold) {
      decisionStatus = DecisionStatus.uncertain;
      displayPrediction = 'Kemungkinan $predictedLabel';
      decisionMessage =
          'Kemungkinan $predictedLabel, untuk kepastian silakan konsultasi ke dokter ahli.';
      decisionNote = 'Untuk kepastian silakan konsultasi ke dokter ahli.';
    } else {
      decisionStatus = DecisionStatus.undetermined;
      displayPrediction = 'Tidak dapat menentukan';
      decisionMessage = 'Aplikasi tidak dapat menentukan hasil klasifikasi.';
      decisionNote = 'Tidak dapat menentukan.';
    }

    return ClassificationResult(
      imageFile: imageFile,
      architecture: architecture,
      label: predictedLabel,
      confidence: confidenceScore,
      allProbability: allProb,
      hemProbability: hemProb,
      inferenceTimeMs: simulatedLatency,
      preprocessingTimeMs: preprocessingTimeMs,
      timestamp: DateTime.now(),
      isSimulatedFallback: true,
      decisionStatus: decisionStatus,
      displayPrediction: displayPrediction,
      decisionMessage: decisionMessage,
      decisionNote: decisionNote,
    );
  }

  /// Melepaskan resource memori seluruh interpreter TFLite saat aplikasi ditutup.
  void dispose() {
    for (final interpreter in _interpreters.values) {
      interpreter.close();
    }
    _interpreters.clear();
  }
}

/// Parameter transfer ke Background Isolate untuk operasi pre-processing citra
class _PreprocessWorkerParams {
  final Uint8List imageBytes;
  final bool useClaheOnTensor;
  final bool applyColabMeanStd;
  final bool validateBloodCell;

  const _PreprocessWorkerParams({
    required this.imageBytes,
    required this.useClaheOnTensor,
    required this.applyColabMeanStd,
    required this.validateBloodCell,
  });
}

/// Hasil pre-processing dari Background Isolate
class _PreprocessWorkerResult {
  final List<List<List<List<double>>>> tensor;
  final img.Image processedImage;

  const _PreprocessWorkerResult({
    required this.tensor,
    required this.processedImage,
  });
}

/// Fungsi pekerja top-level yang dieksekusi pada background thread/isolate via compute()
/// Menjamin main thread/UI Flutter tidak mengalami lag atau frame stuttering.
_PreprocessWorkerResult _preprocessWorkerIsolate(
    _PreprocessWorkerParams params) {
  final img.Image? decodedImage = img.decodeImage(params.imageBytes);
  if (decodedImage == null) {
    throw const TFLiteClassificationException(
      'Format gambar tidak valid atau gagal didekode. Gunakan format JPG, PNG, atau BMP.',
    );
  }

  // 1. Resizing ke 224x224 RGB via Bilinear Interpolation
  final img.Image resizedImage =
      TFLiteHelper.staticApplyResize224x224(decodedImage);

  // Validasi citra sel darah (pewarnaan Wright-Giemsa / C-NMC)
  if (params.validateBloodCell) {
    TFLiteHelper.staticValidateBloodCellImage(resizedImage);
  }

  // 2. Peningkatan kontras CLAHE pada kanal L ruang warna LAB
  final img.Image imageForTensor = params.useClaheOnTensor
      ? TFLiteHelper.staticApplyCLAHE(resizedImage)
      : resizedImage;

  // 3 & 4. Normalisasi Float32 per kanal
  final tensor = TFLiteHelper.staticNormalizeImageToTensor(
    imageForTensor,
    applyColabMeanStd: params.applyColabMeanStd,
  );

  return _PreprocessWorkerResult(
    tensor: tensor,
    processedImage: imageForTensor,
  );
}
