import 'package:flutter_test/flutter_test.dart';
import 'package:app_all_dan_hem/main.dart';
import 'package:app_all_dan_hem/models/classification_result.dart';

void main() {
  group('Pengujian Model Selection & Arsitektur TFLite', () {
    test('Verifikasi konfigurasi asset arsitektur model', () {
      expect(
        ModelArchitecture.mobileNetV3Large.assetPath,
        'assets/MobileNetV3_Large_ALL_HEM_CLAHE_float16.tflite',
      );
      expect(
        ModelArchitecture.mobileNetV3Large.displayName,
        'MobileNetV3-Large',
      );

      expect(
        ModelArchitecture.shuffleNetV2.assetPath,
        'assets/ShuffleNetV2_ALL_HEM_CLAHE_float16.tflite',
      );
      expect(
        ModelArchitecture.shuffleNetV2.displayName,
        'ShuffleNetV2',
      );
    });

    test('Verifikasi konfigurasi ambang batas independen tiap model', () {
      expect(
        ConfidenceThresholdConfig.getHighThreshold(
          ModelArchitecture.mobileNetV3Large,
        ),
        0.90,
      );
      expect(
        ConfidenceThresholdConfig.getUncertainThreshold(
          ModelArchitecture.mobileNetV3Large,
        ),
        0.70,
      );
      expect(
        ConfidenceThresholdConfig.getHighThreshold(
          ModelArchitecture.shuffleNetV2,
        ),
        0.90,
      );
      expect(
        ConfidenceThresholdConfig.getUncertainThreshold(
          ModelArchitecture.shuffleNetV2,
        ),
        0.70,
      );
    });

    testWidgets(
        'Verifikasi pemilihan model di Beranda (Mode User & Mode Riset) tanpa label Default',
        (WidgetTester tester) async {
      await tester.pumpWidget(const AllHemClassifierApp());

      // Selesaikan splash screen / onboarding dan masuk ke Beranda
      await tester.pumpAndSettle();
      await tester.drag(find.text('HemaVision'), const Offset(-450, 0));
      await tester.pumpAndSettle();
      await tester.drag(
          find.text('Menggunakan\nDeep Learning'), const Offset(-450, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();

      // 1. Verifikasi kedua opsi model tampil di Beranda pada Mode User
      expect(find.text('MobileNetV3-Large'), findsWidgets);
      expect(find.text('Model utama untuk deteksi sel darah'), findsOneWidget);

      expect(find.text('ShuffleNetV2'), findsWidgets);
      expect(find.text('Model alternatif untuk perbandingan'), findsOneWidget);

      // 2. Pastikan TIDAK ADA teks "Default"
      expect(find.text('Default'), findsNothing);

      // 3. Verifikasi indikator awal: MobileNetV3-Large aktif
      expect(find.text('Aktif'), findsOneWidget);
      expect(find.text('Pilih'), findsWidgets);

      // 4. Pilih ShuffleNetV2
      final shuffleNetFinder = find.text('ShuffleNetV2').first;
      await tester.ensureVisible(shuffleNetFinder);
      await tester.tap(shuffleNetFinder);
      await tester.pumpAndSettle();

      // 5. Verifikasi ShuffleNetV2 sekarang aktif
      expect(find.text('Aktif'), findsOneWidget);

      // 6. Pilih kembali MobileNetV3-Large
      final mobileNetFinder = find.text('MobileNetV3-Large').first;
      await tester.ensureVisible(mobileNetFinder);
      await tester.tap(mobileNetFinder);
      await tester.pumpAndSettle();

      // 7. Verifikasi MobileNetV3-Large kembali aktif
      expect(find.text('Aktif'), findsOneWidget);
    });
  });
}
