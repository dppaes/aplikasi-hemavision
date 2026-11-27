import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_all_dan_hem/main.dart';

void main() {
  group('Pengujian AppBar dan Sinkronisasi Kartu Mode Operasional (HemaVision)',
      () {
    testWidgets(
        'Verifikasi AppBar HemaVision, tanpa ikon lonceng, dan sinkronisasi dua arah Mode User <-> Mode Riset',
        (WidgetTester tester) async {
      await tester.pumpWidget(const AllHemClassifierApp());
      await tester.pumpAndSettle();

      // Selesaikan splash screen / onboarding dan masuk ke Beranda
      await tester.drag(find.text('HemaVision'), const Offset(-450, 0));
      await tester.pumpAndSettle();
      await tester.drag(
          find.text('Menggunakan\nDeep Learning'), const Offset(-450, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();

      // 1. Verifikasi Nama Aplikasi di AppBar
      expect(find.text('HemaVision'), findsOneWidget);

      // 2. Verifikasi Ikon Lonceng / Notifikasi Dihapus dari AppBar
      expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
      expect(find.byIcon(Icons.notifications_rounded), findsNothing);
      expect(find.byIcon(Icons.notifications), findsNothing);

      // 3. Verifikasi Status Awal (Mode User aktif)
      // Tombol di AppBar menampilkan "USER" dengan ikon user
      expect(find.text('USER'), findsOneWidget);
      expect(find.byIcon(Icons.person_rounded), findsWidgets);

      // Kartu "MODE OPERASIONAL"
      expect(find.text('MODE OPERASIONAL'), findsOneWidget);
      expect(find.text('Mode User'),
          findsWidgets); // badge di kartu mode dan model
      expect(find.text('MODE USER'), findsOneWidget);
      expect(find.text('MODE RISET'), findsOneWidget);
      expect(find.text('✓ AKTIF'), findsOneWidget); // hanya satu yang aktif

      // 4. Pengguna menekan tombol "MODE RISET" pada kartu
      final modeRisetButton = find.text('MODE RISET');
      await tester.ensureVisible(modeRisetButton);
      await tester.tap(modeRisetButton);
      await tester.pumpAndSettle();

      // Verifikasi sinkronisasi ke Mode Riset:
      // - AppBar berubah menjadi "RISET"
      expect(find.text('RISET'), findsOneWidget);
      expect(find.text('USER'), findsNothing);
      // - Badge kartu berubah menjadi "Mode Riset"
      expect(find.text('Mode Riset'), findsWidgets);

      // 5. Pengguna menekan tombol Mode di AppBar (dari "RISET" untuk beralih kembali)
      final appBarModeBtn = find.text('RISET');
      await tester.tap(appBarModeBtn);
      await tester.pumpAndSettle();

      // Verifikasi sinkronisasi kembali ke Mode User:
      // - AppBar berubah menjadi "USER"
      expect(find.text('USER'), findsOneWidget);
      expect(find.text('RISET'), findsNothing);
      // - Badge kartu berubah menjadi "Mode User"
      expect(find.text('Mode User'), findsWidgets);

      // 6. Pengguna menekan tombol "MODE USER" pada kartu
      final modeUserButton = find.text('MODE USER');
      await tester.ensureVisible(modeUserButton);
      await tester.tap(modeUserButton);
      await tester.pumpAndSettle();

      expect(find.text('USER'), findsOneWidget);
      expect(find.text('Mode User'), findsWidgets);
    });
  });
}
