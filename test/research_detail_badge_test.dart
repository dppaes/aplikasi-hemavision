import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_all_dan_hem/main.dart';
import 'package:app_all_dan_hem/models/classification_result.dart';

void main() {
  group('Pengujian Responsivitas Badge On-Device pada Detail Riset', () {
    final dummyFile = File('dummy_cell.jpg');

    final sampleResult = ClassificationResult(
      imageFile: dummyFile,
      architecture: ModelArchitecture.mobileNetV3Large,
      label: 'ALL',
      confidence: 0.9421,
      allProbability: 0.9421,
      hemProbability: 0.0579,
      inferenceTimeMs: 42,
      preprocessingTimeMs: 15,
      timestamp: DateTime.now(),
      isSimulatedFallback: false,
    );

    testWidgets(
        'Verifikasi badge On-Device tampil utuh tanpa overflow pada layar standar (360x800)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ResultDetailScreen(
            primaryResult: sampleResult,
            initialMode: AppMode.penelitian,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka visualisasi detail riset
      await tester.tap(find.text('Lihat Detail Hasil & Visualisasi'));
      await tester.pumpAndSettle();

      // Verifikasi judul model dan badge On-Device
      expect(find.textContaining('MobileNetV3-Large'), findsWidgets);
      expect(find.text('On-Device'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

      // Verifikasi tidak ada error overflow
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Verifikasi badge On-Device tetap responsif tanpa overflow pada layar sempit (300x800)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(300, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ResultDetailScreen(
            primaryResult: sampleResult,
            initialMode: AppMode.penelitian,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka visualisasi detail riset
      await tester.ensureVisible(find.text('Lihat Detail Hasil & Visualisasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Detail Hasil & Visualisasi'));
      await tester.pumpAndSettle();

      // Pada layar sempit (< 320px), tata letak vertikal aktif dan teks tetap utuh
      expect(find.textContaining('MobileNetV3-Large'), findsWidgets);
      expect(find.text('On-Device'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

      // Verifikasi tidak ada error overflow
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Verifikasi badge On-Device pada mode dual model (primer & sekunder) pada layar lebar (412x900)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final secondaryResult = ClassificationResult(
        imageFile: dummyFile,
        architecture: ModelArchitecture.shuffleNetV2,
        label: 'ALL',
        confidence: 0.8210,
        allProbability: 0.8210,
        hemProbability: 0.1790,
        inferenceTimeMs: 29,
        preprocessingTimeMs: 14,
        timestamp: DateTime.now(),
        isSimulatedFallback: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ResultDetailScreen(
            primaryResult: sampleResult,
            comparisonResult: secondaryResult,
            initialMode: AppMode.penelitian,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Lihat Detail Hasil & Visualisasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Detail Hasil & Visualisasi'));
      await tester.pumpAndSettle();

      // Kedua kartu model riset memiliki badge On-Device
      expect(find.text('On-Device'), findsNWidgets(2));
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));

      // Bebas dari error overflow
      expect(tester.takeException(), isNull);
    });
  });
}
