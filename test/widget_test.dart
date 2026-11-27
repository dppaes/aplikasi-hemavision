import 'package:flutter_test/flutter_test.dart';
import 'package:app_all_dan_hem/main.dart';

void main() {
  testWidgets('Onboarding 3 slide dan Beranda HemaVision smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AllHemClassifierApp());
    await tester.pumpAndSettle();

    // Verifikasi Slide 1
    expect(find.text('HemaVision'), findsOneWidget);
    expect(
        find.text('Klasifikasi Citra Mikroskopis Sel Darah'), findsOneWidget);

    // Swipe ke Slide 2
    await tester.drag(find.text('HemaVision'), const Offset(-450, 0));
    await tester.pumpAndSettle();
    expect(find.text('Menggunakan\nDeep Learning'), findsOneWidget);

    // Swipe ke Slide 3
    await tester.drag(
        find.text('Menggunakan\nDeep Learning'), const Offset(-450, 0));
    await tester.pumpAndSettle();
    expect(find.text('Mulai Klasifikasi'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);

    // Tap tombol "Mulai" untuk masuk ke Beranda
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang'), findsOneWidget);
    expect(find.text('Model Klasifikasi'), findsOneWidget);
    expect(find.text('MULAI KLASIFIKASI'), findsOneWidget);
    expect(find.text('Ambil Foto'), findsOneWidget);
    expect(find.text('Pilih Galeri'), findsOneWidget);
    expect(find.text('Hasil Terakhir'), findsOneWidget);
  });

  testWidgets(
      'Verifikasi 4 tab BottomNavigationBar dan navigasi Info Model serta Tentang',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AllHemClassifierApp());
    await tester.pumpAndSettle();

    // Swipe melalui onboarding ke Slide 3 lalu tekan Mulai
    await tester.drag(find.text('HemaVision'), const Offset(-450, 0));
    await tester.pumpAndSettle();
    await tester.drag(
        find.text('Menggunakan\nDeep Learning'), const Offset(-450, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsWidgets);
    expect(find.text('Riwayat'), findsWidgets);
    expect(find.text('Info Model'), findsWidgets);
    expect(find.text('Tentang'), findsWidgets);

    // Buka tab Info Model
    await tester.tap(find.text('Info Model'));
    await tester.pumpAndSettle();
    expect(find.text('Informasi Model'), findsOneWidget);
    expect(find.text('MobileNetV3-Large'), findsWidgets);

    // Buka tab Tentang
    await tester.tap(find.text('Tentang'));
    await tester.pumpAndSettle();
    expect(find.text('Daffa Wiryawan'), findsOneWidget);
    expect(find.text('220411010079'), findsOneWidget);
    expect(find.text('Teknik Komputer'), findsOneWidget);
  });
}
