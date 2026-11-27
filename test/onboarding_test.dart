import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_all_dan_hem/main.dart';

void main() {
  group('Pengujian Onboarding / Splash Screen 3 Slide', () {
    testWidgets('Verifikasi Slide 1, Slide 2, Slide 3, Dots, dan Tombol Mulai',
        (WidgetTester tester) async {
      await tester.pumpWidget(const AllHemClassifierApp());
      await tester.pumpAndSettle();

      // ==========================
      // SLIDE 1
      // ==========================
      expect(find.text('HemaVision'), findsOneWidget);
      expect(
        find.text('Klasifikasi Citra Mikroskopis Sel Darah'),
        findsOneWidget,
      );
      expect(
        find.text('MobileNetV3-Large & ShuffleNetV2'),
        findsOneWidget,
      );

      // Verifikasi TIDAK ADA tombol navigasi yang dilarang pada Slide 1
      expect(find.text('Lewati'), findsNothing);
      expect(find.text('Selanjutnya'), findsNothing);
      expect(find.text('Next'), findsNothing);
      expect(find.text('Skip'), findsNothing);

      // ==========================
      // SLIDE 2 (Swipe ke kiri)
      // ==========================
      await tester.drag(find.text('HemaVision'), const Offset(-450, 0));
      await tester.pumpAndSettle();

      expect(find.text('Menggunakan\nDeep Learning'), findsOneWidget);
      expect(
        find.text(
            'Menggunakan MobileNetV3-Large dan ShuffleNetV2 untuk melakukan klasifikasi citra sel darah.'),
        findsOneWidget,
      );
      // Badge model AI
      expect(find.text('MobileNetV3-\nLarge'), findsOneWidget);
      expect(find.text('ShuffleNetV2'), findsOneWidget);

      // Verifikasi TIDAK ADA tombol navigasi yang dilarang pada Slide 2
      expect(find.text('Lewati'), findsNothing);
      expect(find.text('Selanjutnya'), findsNothing);
      expect(find.text('Next'), findsNothing);
      expect(find.text('Skip'), findsNothing);

      // ==========================
      // SLIDE 3 (Swipe ke kiri)
      // ==========================
      await tester.drag(find.text('ShuffleNetV2'), const Offset(-450, 0));
      await tester.pumpAndSettle();

      expect(find.text('Mulai Klasifikasi'), findsOneWidget);
      expect(
        find.text(
            'Pilih citra mikroskopis sel darah untuk mendapatkan hasil klasifikasi.'),
        findsOneWidget,
      );

      // Tombol Mulai hanya ada di slide 3
      expect(find.text('Mulai'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

      // ==========================
      // NAVIGASI KE BERANDA
      // ==========================
      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();

      // Memastikan berhasil masuk ke Beranda
      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(find.text('Model Klasifikasi'), findsOneWidget);
    });
  });
}
