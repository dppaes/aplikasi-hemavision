import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_all_dan_hem/pages/about_page.dart';

void main() {
  testWidgets('Verifikasi tampilan Halaman Tentang Aplikasi sesuai spesifikasi',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AboutPage(),
      ),
    );

    // 1. Verifikasi AppBar
    expect(find.text('Tentang Aplikasi'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);

    // 2. Verifikasi Header Identitas Aplikasi
    expect(find.text('HemaVision'), findsOneWidget);
    expect(find.text('Versi 1.0.0'), findsOneWidget);

    // 3. Verifikasi Seksi Deskripsi
    expect(find.text('Deskripsi'), findsOneWidget);
    expect(
      find.textContaining('Aplikasi klasifikasi citra mikroskopis sel darah'),
      findsOneWidget,
    );

    // 4. Verifikasi Seksi Peneliti
    expect(find.text('Peneliti'), findsOneWidget);
    expect(find.text('Daffa Wiryawan'), findsOneWidget);
    expect(find.text('220411010079'), findsOneWidget);
    expect(find.text('Program Studi'), findsOneWidget);
    expect(find.text('Teknik Komputer'), findsOneWidget);
    expect(find.text('Universitas Syiah Kuala'), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    expect(find.byIcon(Icons.school_rounded), findsOneWidget);

    // 5. Verifikasi Tombol Kembali
    expect(find.text('Kembali'), findsOneWidget);
  });
}
