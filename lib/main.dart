import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'models/benchmark_models.dart';
import 'models/classification_result.dart';
import 'services/tflite_helper.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AllHemClassifierApp());
}

/// Palet warna resmi dari sistem desain Google Stitch:
/// "Clinical Hematology Research Interface" (Project: ALL and HEM Classifier)
class StitchColors {
  static const Color surface = Color(0xFFF8F9FF);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFEFF4FF);
  static const Color surfaceContainer = Color(0xFFE5EEFF);
  static const Color surfaceContainerHigh = Color(0xFFDCE9FF);
  static const Color surfaceContainerHighest = Color(0xFFD3E4FE);

  static const Color primary = Color(0xFF000000);
  static const Color primaryContainer = Color(0xFF131B2E);
  static const Color inverseSurface = Color(0xFF213145);
  static const Color inverseOnSurface = Color(0xFFEAF1FF);

  static const Color secondary = Color(0xFF006398);
  static const Color secondaryContainer = Color(0xFF5BB8FE);
  static const Color secondaryFixed = Color(0xFFCCE5FF);
  static const Color onSecondaryFixed = Color(0xFF001D31);

  static const Color onSurface = Color(0xFF0B1C30);
  static const Color onSurfaceVariant = Color(0xFF45464D);
  static const Color outline = Color(0xFF76777D);
  static const Color outlineVariant = Color(0xFFC6C6CD);

  static const Color error = Color(0xFFBA1A1A);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
}

class AllHemClassifierApp extends StatelessWidget {
  const AllHemClassifierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HemaVision',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: StitchColors.surface,
        colorScheme: ColorScheme.fromSeed(
          seedColor: StitchColors.secondary,
          surface: StitchColors.surface,
          primary: StitchColors.primaryContainer,
          secondary: StitchColors.secondary,
          error: StitchColors.error,
        ),
        fontFamily: 'Inter',
      ),
      home: const SplashScreen(),
    );
  }
}

/// Halaman Splash Screen saat aplikasi pertama kali dibuka,
/// menampilkan ilustrasi mikroskop & sel darah, judul aplikasi, gelombang biru lembut,
/// serta indikator progres sebelum beralih otomatis ke halaman Beranda.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _navigateToMain() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, __, ___) => const MainShellScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Latar belakang gelombang lembut di bagian atas dan bawah
          const CustomPaint(
            painter: _SplashWavesPainter(),
          ),

          SafeArea(
            child: Column(
              children: [
                // PageView horizontal untuk 3 slide onboarding
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (int index) {
                      setState(() {
                        _currentPage = index;
                      });
                    },
                    children: [
                      // Slide 1: HemaVision
                      _OnboardingSlideContent(
                        isActive: _currentPage == 0,
                        illustration: _buildSlide1Illustration(),
                        title: 'HemaVision',
                        subtitle: 'Klasifikasi Citra Mikroskopis Sel Darah',
                        description: 'MobileNetV3-Large & ShuffleNetV2',
                      ),

                      // Slide 2: Menggunakan Deep Learning
                      _OnboardingSlideContent(
                        isActive: _currentPage == 1,
                        illustration: _buildSlide2Illustration(),
                        title: 'Menggunakan\nDeep Learning',
                        subtitle: null,
                        description:
                            'Menggunakan MobileNetV3-Large dan ShuffleNetV2 untuk melakukan klasifikasi citra sel darah.',
                      ),

                      // Slide 3: Mulai Klasifikasi
                      _OnboardingSlideContent(
                        isActive: _currentPage == 2,
                        illustration: _buildSlide3Illustration(),
                        title: 'Mulai Klasifikasi',
                        subtitle: null,
                        description:
                            'Pilih citra mikroskopis sel darah untuk mendapatkan hasil klasifikasi.',
                      ),
                    ],
                  ),
                ),

                // Area kontrol bawah (Pagination Dots & Tombol Mulai)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Indikator Titik (Pagination Dots)
                      _buildPaginationDots(),

                      const SizedBox(height: 18),

                      // Slot Tombol: Tetap memiliki tinggi konsisten 50px agar posisi dots tidak meloncat
                      SizedBox(
                        height: 50,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 400),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          transitionBuilder:
                              (Widget child, Animation<double> animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: Tween<double>(begin: 0.92, end: 1.0)
                                    .animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: _currentPage == 2
                              ? Center(
                                  key: const ValueKey('start_button'),
                                  child: SizedBox(
                                    width: 260,
                                    height: 48,
                                    child: ElevatedButton(
                                      onPressed: _navigateToMain,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF1976D2),
                                        foregroundColor: Colors.white,
                                        elevation: 2,
                                        shadowColor: const Color(0x331976D2),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(25),
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Mulai',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.3,
                                            ),
                                          ),
                                          SizedBox(width: 8),
                                          Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey('empty_slot')),
                        ),
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final bool isActive = _currentPage == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 4.0),
          width: isActive ? 22 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF1976D2) : const Color(0xFFC7DEFA),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  /// Ilustrasi Slide 1: Logo Resmi HemaVision
  Widget _buildSlide1Illustration() {
    return Center(
      child: SizedBox(
        width: 190,
        height: 190,
        child: Image.asset(
          'assets/images/hemavision_logo.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  /// Ilustrasi Slide 2: AI Neural Chip + Badge MobileNetV3-Large & ShuffleNetV2
  Widget _buildSlide2Illustration() {
    return SizedBox(
      width: 270,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Lingkaran latar belakang lembut
          Container(
            width: 172,
            height: 172,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFE8F2FD),
            ),
          ),

          // Garis sirkuit terpancar
          const SizedBox(
            width: 180,
            height: 180,
            child: CustomPaint(
              painter: _CircuitTracesPainter(),
            ),
          ),

          // Garis horizontal penghubung ke badge kiri dan kanan
          Positioned(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 2,
                  color: const Color(0xFF1E88E5),
                ),
                const SizedBox(width: 66),
                Container(
                  width: 32,
                  height: 2,
                  color: const Color(0xFF8E24AA),
                ),
              ],
            ),
          ),

          // Chip AI neural di bagian tengah
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: const Color(0xFF1976D2),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x331976D2),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.psychology_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
          ),

          // Badge model kiri: MobileNetV3-Large
          Positioned(
            left: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF1E88E5),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x241E88E5),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Text(
                'MobileNetV3-\nLarge',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
            ),
          ),

          // Badge model kanan: ShuffleNetV2
          Positioned(
            right: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF8E24AA),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x248E24AA),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Text(
                'ShuffleNetV2',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Ilustrasi Slide 3: Smartphone scanning citra sel darah + Galeri & Cloud upload
  Widget _buildSlide3Illustration() {
    return SizedBox(
      width: 250,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Lingkaran latar belakang lembut
          Container(
            width: 172,
            height: 172,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFE8F2FD),
            ),
          ),

          // Frame Smartphone di kanan
          Positioned(
            right: 44,
            child: Container(
              width: 82,
              height: 132,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF1565C0),
                  width: 3.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x201565C0),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Speaker notch di bagian atas
                  Positioned(
                    top: 5,
                    child: Container(
                      width: 20,
                      height: 3,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1565C0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  // Area pemindaian citra mikroskopis
                  Container(
                    margin: const EdgeInsets.fromLTRB(6, 16, 6, 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7FAFD),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Reticle / sudut fokus scanner
                        const Positioned.fill(
                          child: Padding(
                            padding: EdgeInsets.all(4.0),
                            child: CustomPaint(
                              painter: _ScanReticlePainter(),
                            ),
                          ),
                        ),

                        // Citra sel darah di tengah scanner
                        _buildStainedCell(
                          size: 30,
                          nucleusColor: const Color(0xFF6A1B9A),
                          cytoplasmColor: const Color(0xFFBA68C8),
                        ),
                      ],
                    ),
                  ),

                  // Indikator tombol home di bawah
                  Positioned(
                    bottom: 4,
                    child: Container(
                      width: 18,
                      height: 2.5,
                      decoration: BoxDecoration(
                        color: const Color(0xFF90CAF9),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Kartu foto galeri 1 (belakang) di kiri
          Positioned(
            left: 36,
            top: 40,
            child: Container(
              width: 30,
              height: 26,
              decoration: BoxDecoration(
                color: const Color(0xFF90CAF9),
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(
                Icons.image_outlined,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),

          // Kartu foto galeri 2 (depan) di kiri
          Positioned(
            left: 26,
            top: 56,
            child: Container(
              width: 34,
              height: 30,
              decoration: BoxDecoration(
                color: const Color(0xFF42A5F5),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x20000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.image_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),

          // Panah melengkung dari gambar ke smartphone
          const Positioned(
            left: 56,
            top: 60,
            child: SizedBox(
              width: 32,
              height: 32,
              child: CustomPaint(
                painter: _CurvedArrowPainter(),
              ),
            ),
          ),

          // Badge lingkaran tombol Cloud Upload di kiri bawah
          Positioned(
            left: 32,
            bottom: 38,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: Color(0xFF1976D2),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x331976D2),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.cloud_upload_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Helper untuk menggambar sel darah yang diwarnai Giemsa / Leishman
  Widget _buildStainedCell({
    required double size,
    required Color nucleusColor,
    required Color cytoplasmColor,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cytoplasmColor.withValues(alpha: 0.55),
        border: Border.all(color: cytoplasmColor, width: 1.2),
      ),
      child: Center(
        child: Container(
          width: size * 0.58,
          height: size * 0.58,
          decoration: BoxDecoration(
            color: nucleusColor,
            borderRadius: BorderRadius.circular(size * 0.25),
          ),
        ),
      ),
    );
  }
}

/// Widget slide onboarding individual dengan animasi Fade, Scale, dan Slide ringan
class _OnboardingSlideContent extends StatefulWidget {
  final Widget illustration;
  final String title;
  final String? subtitle;
  final String description;
  final bool isActive;

  const _OnboardingSlideContent({
    required this.illustration,
    required this.title,
    this.subtitle,
    required this.description,
    required this.isActive,
  });

  @override
  State<_OnboardingSlideContent> createState() =>
      _OnboardingSlideContentState();
}

class _OnboardingSlideContentState extends State<_OnboardingSlideContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Animasi ilustrasi: Fade In + Scale 0.92 -> 1.0 (~500ms, Curves.easeOut)
  late final Animation<double> _illustrationFade;
  late final Animation<double> _illustrationScale;

  // Animasi judul: Fade In + Slide dari bawah (~400ms, Curves.easeOut)
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;

  // Animasi deskripsi: Fade In + Slide dari bawah secara ringan (staggered)
  late final Animation<double> _descFade;
  late final Animation<Offset> _descSlide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
      value: widget.isActive ? 0.0 : 1.0,
    );

    _illustrationFade = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      ),
    );

    _illustrationScale = Tween<double>(
      begin: 0.92,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.90, curve: Curves.easeOut),
      ),
    );

    _titleFade = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.82, curve: Curves.easeOut),
      ),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0.0, 0.16),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.82, curve: Curves.easeOut),
      ),
    );

    _descFade = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.28, 1.0, curve: Curves.easeOut),
      ),
    );

    _descSlide = Tween<Offset>(
      begin: const Offset(0.0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.28, 1.0, curve: Curves.easeOut),
      ),
    );

    if (widget.isActive) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _OnboardingSlideContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxIllustrationHeight =
            (constraints.maxHeight * 0.42).clamp(160.0, 220.0);
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 16),

                  // Area Ilustrasi dengan Animasi Fade & Scale
                  SizedBox(
                    height: maxIllustrationHeight,
                    child: Center(
                      child: FadeTransition(
                        opacity: _illustrationFade,
                        child: ScaleTransition(
                          scale: _illustrationScale,
                          child: widget.illustration,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Judul Slide dengan Animasi Fade & Slide
                  SlideTransition(
                    position: _titleSlide,
                    child: FadeTransition(
                      opacity: _titleFade,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F2E52),
                              letterSpacing: 0.2,
                              height: 1.25,
                            ),
                          ),
                          if (widget.subtitle != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              widget.subtitle!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1976D2),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Deskripsi Slide dengan Animasi Fade & Slide (Staggered)
                  SlideTransition(
                    position: _descSlide,
                    child: FadeTransition(
                      opacity: _descFade,
                      child: Text(
                        widget.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF607286),
                          height: 1.48,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// CustomPainter untuk sirkuit neural pada Slide 2
class _CircuitTracesPainter extends CustomPainter {
  const _CircuitTracesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF90CAF9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = const Color(0xFF64B5F6)
      ..style = PaintingStyle.fill;

    final double cx = size.width / 2;
    final double cy = size.height / 2;

    final List<List<Offset>> traces = [
      [
        Offset(cx - 24, cy - 20),
        Offset(cx - 40, cy - 36),
        Offset(cx - 58, cy - 36)
      ],
      [
        Offset(cx + 24, cy - 20),
        Offset(cx + 40, cy - 36),
        Offset(cx + 58, cy - 36)
      ],
      [
        Offset(cx - 24, cy + 20),
        Offset(cx - 40, cy + 36),
        Offset(cx - 58, cy + 36)
      ],
      [
        Offset(cx + 24, cy + 20),
        Offset(cx + 40, cy + 36),
        Offset(cx + 58, cy + 36)
      ],
      [Offset(cx, cy - 28), Offset(cx, cy - 48)],
      [Offset(cx, cy + 28), Offset(cx, cy + 48)],
    ];

    for (final trace in traces) {
      final path = Path()..moveTo(trace[0].dx, trace[0].dy);
      for (int i = 1; i < trace.length; i++) {
        path.lineTo(trace[i].dx, trace[i].dy);
      }
      canvas.drawPath(path, linePaint);
      canvas.drawCircle(trace.last, 2.8, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// CustomPainter untuk sudut fokus kamera scanner pada Slide 3
class _ScanReticlePainter extends CustomPainter {
  const _ScanReticlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1E88E5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    const double cornerLength = 7.0;
    final double w = size.width;
    final double h = size.height;

    // Top-left
    canvas.drawLine(const Offset(0, 0), const Offset(cornerLength, 0), paint);
    canvas.drawLine(const Offset(0, 0), const Offset(0, cornerLength), paint);

    // Top-right
    canvas.drawLine(Offset(w, 0), Offset(w - cornerLength, 0), paint);
    canvas.drawLine(Offset(w, 0), Offset(w, cornerLength), paint);

    // Bottom-left
    canvas.drawLine(Offset(0, h), Offset(cornerLength, h), paint);
    canvas.drawLine(Offset(0, h), Offset(0, h - cornerLength), paint);

    // Bottom-right
    canvas.drawLine(Offset(w, h), Offset(w - cornerLength, h), paint);
    canvas.drawLine(Offset(w, h), Offset(w, h - cornerLength), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// CustomPainter untuk panah melengkung pada Slide 3
class _CurvedArrowPainter extends CustomPainter {
  const _CurvedArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1E88E5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.1, size.height * 0.25)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.1,
        size.width * 0.85,
        size.height * 0.72,
      );
    canvas.drawPath(path, paint);

    final arrowPaint = Paint()
      ..color = const Color(0xFF1E88E5)
      ..style = PaintingStyle.fill;
    final arrowPath = Path()
      ..moveTo(size.width * 0.85, size.height * 0.72)
      ..lineTo(size.width * 0.65, size.height * 0.58)
      ..lineTo(size.width * 0.72, size.height * 0.82)
      ..close();
    canvas.drawPath(arrowPath, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// CustomPainter untuk menggambar gelombang biru muda lembut di bagian atas dan bawah
/// sesuai desain Splash Screen.
class _SplashWavesPainter extends CustomPainter {
  const _SplashWavesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Gelombang lembut di bagian atas layar
    final Path topWavePath = Path()
      ..moveTo(0, 0)
      ..lineTo(0, h * 0.145)
      ..quadraticBezierTo(w * 0.28, h * 0.125, w * 0.56, h * 0.135)
      ..quadraticBezierTo(w * 0.82, h * 0.142, w, h * 0.095)
      ..lineTo(w, 0)
      ..close();

    final Paint topWavePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFEAF3FF),
          Color(0xFFF6FAFF),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.16));

    canvas.drawPath(topWavePath, topWavePaint);

    // 2. Gelombang belakang (lapisan atas) di bagian bawah layar
    final Path bottomBackWave = Path()
      ..moveTo(0, h * 0.935)
      ..quadraticBezierTo(w * 0.25, h * 0.905, w * 0.52, h * 0.895)
      ..quadraticBezierTo(w * 0.78, h * 0.882, w, h * 0.875)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final Paint bottomBackPaint = Paint()
      ..color = const Color(0xFFE5EFFE)
      ..style = PaintingStyle.fill;

    canvas.drawPath(bottomBackWave, bottomBackPaint);

    // 3. Gelombang depan (lapisan bawah) di bagian bawah layar
    final Path bottomFrontWave = Path()
      ..moveTo(0, h * 0.962)
      ..quadraticBezierTo(w * 0.30, h * 0.918, w * 0.58, h * 0.928)
      ..quadraticBezierTo(w * 0.82, h * 0.936, w, h * 0.915)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final Paint bottomFrontPaint = Paint()
      ..color = const Color(0xFFC3DCFC)
      ..style = PaintingStyle.fill;

    canvas.drawPath(bottomFrontWave, bottomFrontPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Layar utama dengan Bottom Navigation Bar (Beranda, Riwayat, Detail Model)
/// sesuai desain Google Stitch.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final TFLiteHelper _tfliteHelper = TFLiteHelper();
  final ImagePicker _imagePicker = ImagePicker();

  /// Indeks tab aktif pada BottomNavigationBar (0: Beranda, 1: Riwayat, 2: Model)
  int _currentTabIndex = 0;

  /// Arsitektur model yang dipilih pengguna saat ini
  ModelArchitecture _selectedArchitecture = ModelArchitecture.mobileNetV3Large;

  /// Opsi untuk mengeksekusi kedua model sekaligus guna membandingkan hasil & latensi
  bool _compareBothModels = false;

  /// Gambar mikroskopis yang dipilih dari Kamera atau Galeri
  File? _selectedImage;

  /// Status loading saat proses pre-processing dan inferensi berlangsung
  bool _isProcessing = false;

  /// Tahap pipeline saat ini untuk ditampilkan pada indikator progres
  String _pipelineStageText = '';

  /// Riwayat hasil klasifikasi yang disimpan selama sesi penggunaan
  final List<ClassificationResult> _historyList = [];

  /// Filter aktif pada halaman Riwayat
  String _historyFilter = 'Semua';

  /// Mode operasional aplikasi: Mode User (skrining sederhana) vs Mode Penelitian (detail riset & komparasi)
  AppMode _currentAppMode = AppMode.user;

  /// Status pelaksanaan benchmark multi-sesi skripsi (10 sesi x 50 run)
  bool _isBenchmarking = false;
  String _benchmarkStatusText = '';
  double _benchmarkProgressFraction = 0.0;
  DualModelBenchmarkReport? _latestDualBenchmarkReport;
  ModelBenchmarkReport? _latestSingleBenchmarkReport;

  @override
  void initState() {
    super.initState();
    // Inisialisasi awal model TFLite di latar belakang
    _initializeModels();
  }

  Future<void> _initializeModels() async {
    await _tfliteHelper.loadAllModels();
    if (mounted) {
      setState(() {});
    }
  }

  /// Memilih model TFLite aktif (MobileNetV3-Large atau ShuffleNetV2)
  void _selectModelArchitecture(ModelArchitecture arch) {
    setState(() {
      _selectedArchitecture = arch;
      _compareBothModels = false;
    });

    debugPrint('[MODEL AKTIF]: ${arch.displayName}');
    debugPrint('[TFLITE ASSET]: ${arch.assetPath}');

    // Muat model ke memori jika belum dimuat
    if (!_tfliteHelper.isModelLoaded(arch)) {
      _tfliteHelper.loadModel(arch).then((_) {
        debugPrint(
            '[TFLiteHelper] Model ${arch.displayName} siap digunakan untuk inferensi.');
      }).catchError((e) {
        debugPrint(
            '[TFLiteHelper] Catatan pemuatan model ${arch.displayName}: $e');
      });
    }
  }

  /// Memilih mode komparasi dual model (MobileNetV3-Large & ShuffleNetV2)
  void _selectCompareBothModels() {
    setState(() {
      _compareBothModels = true;
    });
    debugPrint(
        '[MODEL AKTIF]: Mode Komparasi (MobileNetV3-Large & ShuffleNetV2)');
    debugPrint(
      '[TFLITE ASSET]: assets/MobileNetV3_Large_ALL_HEM_CLAHE_float16.tflite & assets/ShuffleNetV2_ALL_HEM_CLAHE_float16.tflite',
    );

    _tfliteHelper.loadAllModels().catchError((e) {
      debugPrint('[TFLiteHelper] Catatan preload komparasi dual models: $e');
      return <ModelArchitecture, String?>{};
    });
  }

  @override
  void dispose() {
    _tfliteHelper.dispose();
    super.dispose();
  }

  /// Fungsi untuk mengambil gambar dari Kamera atau Galeri menggunakan image_picker
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 95,
      );

      if (pickedFile != null && mounted) {
        setState(() {
          _selectedImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(
        'Gagal memuat gambar dari ${source == ImageSource.camera ? "kamera" : "galeri"}: $e',
      );
    }
  }

  /// Menyiapkan file gambar aktif (menggunakan cell_sample_01.png bawaan jika pengguna belum memilih foto lain)
  Future<File> _resolveActiveImageFile() async {
    if (_selectedImage != null) {
      return _selectedImage!;
    }
    final ByteData byteData =
        await rootBundle.load('assets/images/cell_sample_01.png');
    final File sampleFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}cell_sample_01.png',
    );
    await sampleFile.writeAsBytes(
      byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      ),
      flush: true,
    );
    return sampleFile;
  }

  /// Memuat sampel citra mikroskopis bawaan untuk kemudahan pengujian/demonstrasi
  Future<void> _loadSampleImage() async {
    try {
      final File sampleFile = await _resolveActiveImageFile();
      if (mounted) {
        setState(() {
          _selectedImage = sampleFile;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sampel uji citra sel darah berhasil dimuat.'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Gagal memuat sampel uji: $e');
      }
    }
  }

  /// Menjalankan alur pre-processing (Resize Bilinear 224x224 -> Normalisasi Mean/Std)
  /// dan inferensi model TFLite.
  Future<void> _runClassification() async {
    setState(() {
      _isProcessing = true;
      _pipelineStageText =
          '1/3 Pre-processing: Bilinear Resize (224×224) & Normalisasi Mean/Std...';
    });

    try {
      final File targetImageFile = await _resolveActiveImageFile();

      // Beri jeda mikro agar UI dapat merender indikator tahapan pre-processing
      await Future<void>.delayed(const Duration(milliseconds: 120));

      setState(() {
        _pipelineStageText =
            '2/3 Normalisasi Tensor Float32 [0, 1] & Eksekusi Inferensi TFLite...';
      });

      debugPrint('[MODEL AKTIF]: ${_selectedArchitecture.displayName}');
      debugPrint('[TFLITE ASSET]: ${_selectedArchitecture.assetPath}');

      // Jalankan klasifikasi model utama (atau kedua model jika mode komparasi aktif)
      ClassificationResult primaryResult;
      ClassificationResult? comparisonResult;

      if (_compareBothModels) {
        final dualMap = await _tfliteHelper.classifyDualModels(
          imageFile: targetImageFile,
        );
        primaryResult = dualMap[_selectedArchitecture]!;
        final ModelArchitecture otherArch =
            _selectedArchitecture == ModelArchitecture.mobileNetV3Large
                ? ModelArchitecture.shuffleNetV2
                : ModelArchitecture.mobileNetV3Large;
        comparisonResult = dualMap[otherArch];
      } else {
        primaryResult = await _tfliteHelper.classifyImage(
          imageFile: targetImageFile,
          architecture: _selectedArchitecture,
        );
      }

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _pipelineStageText = '';
        // Simpan otomatis ke riwayat
        _historyList.insert(0, primaryResult);
        if (comparisonResult != null) {
          _historyList.insert(1, comparisonResult);
        }
      });

      if (!mounted) return;

      // Tampilkan Pop-up Klasifikasi Selesai (sesuai Screen 2.2 Stitch) lalu buka Halaman Hasil
      await _showClassificationCompletedDialog(
        primaryResult: primaryResult,
        comparisonResult: comparisonResult,
      );
    } on TFLiteClassificationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _pipelineStageText = '';
      });
      if (e.message.startsWith('BUKAN_CITRA_SEL_DARAH|')) {
        final List<String> parts = e.message.split('|');
        final String reason = parts.length > 1
            ? parts[1]
            : 'Citra yang dimasukkan bukan citra mikroskopis sel darah.';
        final String wrightGiemsaPct = parts.length > 2 ? parts[2] : '0.0%';
        final String nonBloodPct = parts.length > 3 ? parts[3] : '-';
        await _showInvalidBloodCellDialog(
          reason: reason,
          wrightGiemsaPct: wrightGiemsaPct,
          nonBloodPct: nonBloodPct,
        );
      } else {
        _showErrorSnackBar(e.message);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _pipelineStageText = '';
      });
      _showErrorSnackBar('Terjadi kesalahan tak terduga saat klasifikasi: $e');
    }
  }

  /// Menampilkan dialog peringatan apabila foto yang dipilih/dipotret BUKAN
  /// citra mikroskopis sel darah (sehingga model tidak mengeluarkan prediksi ALL/HEM).
  Future<void> _showInvalidBloodCellDialog({
    required String reason,
    required String wrightGiemsaPct,
    required String nonBloodPct,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: StitchColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    color: StitchColors.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.biotech_outlined,
                    color: StitchColors.error,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Citra Bukan Sel Darah',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: StitchColors.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Model menghentikan proses inferensi karena foto yang dimasukkan tidak terdeteksi sebagai citra mikroskopis sel darah.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: StitchColors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: StitchColors.errorContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: StitchColors.error.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
                            color: StitchColors.onErrorContainer,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Alasan Penolakan Validasi Citra:',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: StitchColors.onErrorContainer,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        reason,
                        style: const TextStyle(
                          fontSize: 12,
                          color: StitchColors.onSurface,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Pulasan Wright-Giemsa: $wrightGiemsaPct',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: StitchColors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            'Warna Non-Sel: $nonBloodPct',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: StitchColors.onErrorContainer,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      setState(() {
                        _selectedImage = null;
                      });
                      _pickImage(ImageSource.gallery);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: StitchColors.primaryContainer,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text(
                      'Pilih Citra Sel Darah Lain',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    setState(() {
                      _selectedImage = null;
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: StitchColors.onSurfaceVariant,
                  ),
                  child: const Text('Hapus Foto & Tutup'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Waktu terakhir pembaruan UI progres benchmark (untuk throttling)
  DateTime _lastBenchmarkProgressUpdateTime =
      DateTime.fromMillisecondsSinceEpoch(0);

  /// Memulai pengujian performa 10 sesi (10 run per sesi) untuk model tunggal
  Future<void> _startBenchmarkForModel(ModelArchitecture arch) async {
    if (_isBenchmarking || _isProcessing) return;
    setState(() {
      _isBenchmarking = true;
      _benchmarkStatusText =
          'Menyiapkan citra uji & isolasi model ${arch.displayName}...';
      _benchmarkProgressFraction = 0.0;
    });

    try {
      final File targetImageFile = await _resolveActiveImageFile();
      final report = await _tfliteHelper.runMultiSessionBenchmarkSingleModel(
        imageFile: targetImageFile,
        architecture: arch,
        sessionCount: 10,
        warmupRuns: 10,
        inferenceRuns: 10,
        onProgress: (status, fraction) {
          final now = DateTime.now();
          // Throttling pembaruan UI setiap minimal 150ms atau saat awal/selesai agar main thread tidak patah-patah
          if (fraction == 0.0 ||
              fraction >= 1.0 ||
              now.difference(_lastBenchmarkProgressUpdateTime).inMilliseconds >
                  150) {
            _lastBenchmarkProgressUpdateTime = now;
            if (mounted) {
              setState(() {
                _benchmarkStatusText = status;
                _benchmarkProgressFraction = fraction;
              });
            }
          }
        },
      );

      if (!mounted) return;
      setState(() {
        _isBenchmarking = false;
        _latestSingleBenchmarkReport = report;
      });

      final String csvData =
          '# BENCHMARK ${arch.displayName.toUpperCase()} (10 SESI x 10 RUN)\n'
          '# Tanggal: ${report.timestamp.toIso8601String()}\n'
          '# Perangkat: ${report.deviceModel} (${report.cpuCores} Cores)\n'
          '${DualModelBenchmarkReport.csvHeader}\n${report.sessions.map((s) => s.toCsvRow()).join('\n')}';

      final String jsonData =
          const JsonEncoder.withIndent('  ').convert(report.toMap());

      await _showMultiSessionBenchmarkDialog(
        reportText: report.toFormattedSummaryText(),
        titleText: 'Hasil Benchmark (10 Sesi)\n${arch.displayName}',
        csvData: csvData,
        jsonData: jsonData,
        singleReport: report,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBenchmarking = false);
      _showErrorSnackBar('Gagal menjalankan benchmark ${arch.displayName}: $e');
    }
  }

  /// Memulai pengujian performa komparasi kedua model secara bergantian
  /// (10 sesi MobileNetV3 -> Unload -> 10 sesi ShuffleNetV2 -> Unload)
  Future<void> _startBenchmarkDualSequential() async {
    if (_isBenchmarking || _isProcessing) return;
    setState(() {
      _isBenchmarking = true;
      _benchmarkStatusText = 'Menyiapkan citra uji & isolasi model...';
      _benchmarkProgressFraction = 0.0;
    });

    try {
      final File targetImageFile = await _resolveActiveImageFile();
      final dualReport = await _tfliteHelper.runMultiSessionDualModelBenchmark(
        imageFile: targetImageFile,
        sessionCount: 10,
        warmupRuns: 10,
        inferenceRuns: 10,
        onProgress: (status, fraction) {
          final now = DateTime.now();
          // Throttling pembaruan UI setiap minimal 150ms agar main thread bebas dari beban berlebih
          if (fraction == 0.0 ||
              fraction >= 1.0 ||
              now.difference(_lastBenchmarkProgressUpdateTime).inMilliseconds >
                  150) {
            _lastBenchmarkProgressUpdateTime = now;
            if (mounted) {
              setState(() {
                _benchmarkStatusText = status;
                _benchmarkProgressFraction = fraction;
              });
            }
          }
        },
      );

      if (!mounted) return;
      setState(() {
        _isBenchmarking = false;
        _latestDualBenchmarkReport = dualReport;
      });

      await _showMultiSessionBenchmarkDialog(
        reportText: dualReport.toComparisonTableText(),
        titleText: 'Hasil Komparasi Skripsi\n(10 Sesi × 10 Run)',
        csvData: dualReport.toCsv(),
        jsonData: dualReport.toJsonString(),
        dualReport: dualReport,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBenchmarking = false);
      _showErrorSnackBar('Gagal menjalankan komparasi benchmark skripsi: $e');
    }
  }

  /// Menampilkan AlertDialog ringkasan hasil multi-sesi benchmark dengan fitur Salin CSV & JSON
  Future<void> _showMultiSessionBenchmarkDialog({
    required String reportText,
    required String titleText,
    required String csvData,
    required String jsonData,
    ModelBenchmarkReport? singleReport,
    DualModelBenchmarkReport? dualReport,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return BenchmarkDetailDialog(
          reportText: reportText,
          titleText: titleText,
          csvData: csvData,
          jsonData: jsonData,
          singleReport: singleReport ?? _latestSingleBenchmarkReport,
          dualReport: dualReport ?? _latestDualBenchmarkReport,
        );
      },
    );
  }

  /// Panel antarmuka benchmark multi-sesi untuk Mode Riset
  Widget _buildResearchBenchmarkSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF99F6E4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D9488).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.science_rounded,
                  color: Color(0xFF0F766E),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sistem Pengujian Skripsi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF134E4A),
                      ),
                    ),
                    Text(
                      '10 Sesi × 50 Run Terukur (10x Warm-up)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0D9488),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDFA),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF99F6E4)),
                ),
                child: const Text(
                  'On-Device FP16',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0D9488),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Prosedur pengujian independen: model dimuat dan dilepas bergantian tanpa tumpang tindih memori. Mengukur Pre-processing, Inferensi, CPU aktual (getElapsedCpuTime), dan RAM PSS.',
            style: TextStyle(
              fontSize: 11.5,
              color: Color(0xFF475569),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),

          // Jika sedang menjalankan benchmark: tampilkan progress bar dan status
          if (_isBenchmarking) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDFA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF99F6E4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Color(0xFF0D9488),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _benchmarkStatusText,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ),
                      Text(
                        '${(_benchmarkProgressFraction * 100).toInt()}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0D9488),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _benchmarkProgressFraction > 0
                          ? _benchmarkProgressFraction
                          : null,
                      backgroundColor: const Color(0xFFCCFBF1),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF0D9488)),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 3 Tombol Sesuai Ketentuan Spesifikasi Skripsi
          Column(
            children: [
              // Tombol 3: Jalankan Komparasi Kedua Model Bergantian (Paling Menonjol)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: (_isBenchmarking || _isProcessing)
                      ? null
                      : _startBenchmarkDualSequential,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D9488),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFF94A3B8),
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 1.5,
                  ),
                  icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                  label: const Text(
                    'Uji Komparasi Kedua Model (10 Sesi Bergantian)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Tombol 1 & 2: Pengujian Terpisah Single Model
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (_isBenchmarking || _isProcessing)
                          ? null
                          : () => _startBenchmarkForModel(
                              ModelArchitecture.mobileNetV3Large),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1E293B),
                        backgroundColor: const Color(0xFFF8FAFC),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.speed_rounded,
                          size: 16, color: Color(0xFF2563EB)),
                      label: const Text(
                        'MobileNetV3 (10 Sesi)',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (_isBenchmarking || _isProcessing)
                          ? null
                          : () => _startBenchmarkForModel(
                              ModelArchitecture.shuffleNetV2),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1E293B),
                        backgroundColor: const Color(0xFFF8FAFC),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.speed_rounded,
                          size: 16, color: Color(0xFF0D9488)),
                      label: const Text(
                        'ShuffleNetV2 (10 Sesi)',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Tampilan Hasil Terkini (jika sudah ada hasil benchmark)
          if (_latestDualBenchmarkReport != null ||
              _latestSingleBenchmarkReport != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Hasil Benchmark Terakhir',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          if (_latestDualBenchmarkReport != null) {
                            _showMultiSessionBenchmarkDialog(
                              reportText: _latestDualBenchmarkReport!
                                  .toComparisonTableText(),
                              titleText:
                                  'Hasil Komparasi Skripsi\n(10 Sesi × 10 Run)',
                              csvData: _latestDualBenchmarkReport!.toCsv(),
                              jsonData:
                                  _latestDualBenchmarkReport!.toJsonString(),
                              dualReport: _latestDualBenchmarkReport,
                            );
                          } else if (_latestSingleBenchmarkReport != null) {
                            final r = _latestSingleBenchmarkReport!;
                            final String csvData =
                                '# BENCHMARK ${r.model.displayName.toUpperCase()} (10 SESI x 10 RUN)\n'
                                '# Tanggal: ${r.timestamp.toIso8601String()}\n'
                                '# Perangkat: ${r.deviceModel} (${r.cpuCores} Cores)\n'
                                '${DualModelBenchmarkReport.csvHeader}\n${r.sessions.map((s) => s.toCsvRow()).join('\n')}';
                            _showMultiSessionBenchmarkDialog(
                              reportText: r.toFormattedSummaryText(),
                              titleText:
                                  'Hasil Benchmark (10 Sesi)\n${r.model.displayName}',
                              csvData: csvData,
                              jsonData: const JsonEncoder.withIndent('  ')
                                  .convert(r.toMap()),
                              singleReport: r,
                            );
                          }
                        },
                        icon: const Icon(Icons.fullscreen_rounded, size: 14),
                        label: const Text(
                          'Lihat / Ekspor',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF0D9488),
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 0),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _latestDualBenchmarkReport != null
                        ? 'Komparasi 2 Model (10 Sesi x 10 Run) selesai. Data siap diekspor ke CSV/JSON.'
                        : 'Pengujian ${_latestSingleBenchmarkReport!.model.displayName} (10 Sesi) selesai. Data siap diekspor.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Menampilkan Pop-up ringkasan selesai klasifikasi (Modal Klasifikasi Selesai - Sesuai Screen Stitch 11966a3bd5fd4c42aba7e572de16447c)
  Future<void> _showClassificationCompletedDialog({
    required ClassificationResult primaryResult,
    ClassificationResult? comparisonResult,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dual concentric circle success checkmark icon
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDBEAFE),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: Color(0xFF1B5EC9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Klasifikasi Selesai!',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF152445),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Proses inferensi citra mikroskopis berhasil dijalankan pada perangkat mobile.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  buildModelTerpilihBadge(
                    primaryResult,
                    comparisonResult: comparisonResult,
                  ),
                  const SizedBox(height: 12),
                  buildDiagnosaPrediksiCard(
                    primaryResult,
                    mode: _currentAppMode,
                  ),
                  if (_currentAppMode == AppMode.penelitian) ...[
                    const SizedBox(height: 12),
                    buildPerformaKomputasiMobileCard(
                      primaryResult,
                      comparisonResult: comparisonResult,
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: Color(0xFF64748B),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Catatan:\nHasil aplikasi merupakan skrining awal dan bukan diagnosis medis definitif.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Tombol Lihat Detail Hasil & Visualisasi
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ResultDetailScreen(
                              primaryResult: primaryResult,
                              comparisonResult: comparisonResult,
                              initialMode: _currentAppMode,
                              benchmarkReport:
                                  _tfliteHelper.lastBenchmarkReport,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1B5EC9),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Lihat Detail Hasil & Visualisasi',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.chevron_right, size: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Tombol Tutup
                  SizedBox(
                    width: double.infinity,
                    height: 38,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF64748B),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Tutup',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: StitchColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      drawer: _buildAppDrawer(),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF154BB1), Color(0xFF1B58BF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x1F0D2B6B),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: false,
            titleSpacing: 4,
            leading: Builder(
              builder: (ctx) => IconButton(
                onPressed: () => Scaffold.of(ctx).openDrawer(),
                icon: const Icon(
                  Icons.menu_rounded,
                  color: Colors.white,
                  size: 25,
                ),
                tooltip: 'Menu Navigasi',
              ),
            ),
            title: const Text(
              'HemaVision',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
            actions: [
              // Tombol mode dinamis di sisi kanan AppBar (USER / RISET)
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _currentAppMode = _currentAppMode == AppMode.user
                            ? AppMode.penelitian
                            : AppMode.user;
                      });
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _currentAppMode == AppMode.user
                                ? Icons.person_rounded
                                : Icons.science_rounded,
                            size: 14.5,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _currentAppMode == AppMode.user ? 'USER' : 'RISET',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          _buildBerandaTab(),
          _buildRiwayatTab(),
          _buildInfoModelTab(),
          _buildTentangAplikasiTab(),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  /// Drawer navigasi samping aplikasi
  Widget _buildAppDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF154BB1), Color(0xFF1B58BF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Image.asset(
                    'assets/images/hemavision_logo.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.biotech_rounded,
                      color: Color(0xFF174EB6),
                      size: 32,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'HemaVision',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Sistem Klasifikasi Citra Sel Darah',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFFDCE8FC),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(
              Icons.home_outlined,
              color: Color(0xFF174EB6),
            ),
            title: const Text(
              'Beranda',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF12284C),
              ),
            ),
            selected: _currentTabIndex == 0,
            selectedTileColor: const Color(0xFFEFF5FF),
            onTap: () {
              Navigator.of(context).pop();
              setState(() => _currentTabIndex = 0);
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.history_rounded,
              color: Color(0xFF174EB6),
            ),
            title: const Text(
              'Riwayat Klasifikasi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF12284C),
              ),
            ),
            selected: _currentTabIndex == 1,
            selectedTileColor: const Color(0xFFEFF5FF),
            onTap: () {
              Navigator.of(context).pop();
              setState(() => _currentTabIndex = 1);
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.memory_rounded,
              color: Color(0xFF174EB6),
            ),
            title: const Text(
              'Info Model',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF12284C),
              ),
            ),
            selected: _currentTabIndex == 2,
            selectedTileColor: const Color(0xFFEFF5FF),
            onTap: () {
              Navigator.of(context).pop();
              setState(() => _currentTabIndex = 2);
            },
          ),
          const Divider(indent: 16, endIndent: 16, color: Color(0xFFE2E8F0)),
          ListTile(
            leading: const Icon(
              Icons.info_outline,
              color: Color(0xFF174EB6),
            ),
            title: const Text(
              'Tentang Aplikasi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF12284C),
              ),
            ),
            selected: _currentTabIndex == 3,
            selectedTileColor: const Color(0xFFEFF5FF),
            onTap: () {
              Navigator.of(context).pop();
              setState(() => _currentTabIndex = 3);
            },
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Versi 1.0.0 • MobileNetV3 & ShuffleNetV2',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Bottom Navigation Bar (Beranda, Riwayat, Info Model, Tentang) sesuai spesifikasi 4 tab
  Widget _buildBottomNavBar() {
    return Container(
      height: 68,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE4EAF3), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A0F244A),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildBottomNavItem(
            index: 0,
            icon: Icons.home_rounded,
            label: 'Beranda',
          ),
          _buildBottomNavItem(
            index: 1,
            icon: Icons.history_rounded,
            label: 'Riwayat',
          ),
          _buildBottomNavItem(
            index: 2,
            icon: Icons.memory_rounded,
            label: 'Info Model',
          ),
          _buildBottomNavItem(
            index: 3,
            icon: Icons.info_rounded,
            label: 'Tentang',
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final bool isSelected = _currentTabIndex == index;
    const Color activeColor = Color(0xFF174EB6);
    const Color inactiveColor = Color(0xFF6B7888);

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _currentTabIndex = index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 50,
              height: 28,
              decoration: BoxDecoration(
                color:
                    isSelected ? const Color(0xFFDCE8FC) : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.8,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // TAB 1: BERANDA (SAMA PERSIS DENGAN DESAIN BARU)
  // ===========================================================================
  Widget _buildBerandaTab() {
    final bool isMobileNetSelected = !_compareBothModels &&
        _selectedArchitecture == ModelArchitecture.mobileNetV3Large;
    final bool isShuffleNetSelected = !_compareBothModels &&
        _selectedArchitecture == ModelArchitecture.shuffleNetV2;
    final bool isDualSelected = _compareBothModels;

    final ClassificationResult? latestResult =
        _historyList.isNotEmpty ? _historyList.first : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===================================================================
          // KARTU 1: SELAMAT DATANG
          // ===================================================================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE7EEF8)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A0F244A),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selamat Datang',
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF12284C),
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Deteksi dan klasifikasi sel darah\nmenggunakan model deep learning\nuntuk mendukung diagnosis ALL.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF6B7888),
                          height: 1.42,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F5F9),
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Image.asset(
                    'assets/images/hemavision_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ===================================================================
          // KARTU PILIH MODE: MODE USER VS MODE PENELITIAN
          // ===================================================================
          _buildAppModeSelectorCard(),
          const SizedBox(height: 14),

          // ===================================================================
          // KARTU 2: MODEL KLASIFIKASI
          // ===================================================================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE7EEF8)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A0F244A),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: _currentAppMode == AppMode.user
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.memory_rounded,
                                color: Color(0xFF1B58BF),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Model Klasifikasi',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF12284C),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEBF2FE),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Mode User',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1B58BF),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 28, top: 2, bottom: 12),
                        child: Text(
                          'Pilih model yang digunakan untuk deteksi sel darah:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF6B7888),
                          ),
                        ),
                      ),

                      // Opsi 1: MobileNetV3-Large
                      _buildModelOptionRow(
                        title: 'MobileNetV3-Large',
                        subtitle: 'Model utama untuk deteksi sel darah',
                        isSelected: isMobileNetSelected,
                        isDualOption: false,
                        onTap: () => _selectModelArchitecture(
                          ModelArchitecture.mobileNetV3Large,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Opsi 2: ShuffleNetV2
                      _buildModelOptionRow(
                        title: 'ShuffleNetV2',
                        subtitle: 'Model alternatif untuk perbandingan',
                        isSelected: isShuffleNetSelected,
                        isDualOption: false,
                        onTap: () => _selectModelArchitecture(
                          ModelArchitecture.shuffleNetV2,
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.memory_rounded,
                                color: Color(0xFF0D9488),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Model Klasifikasi',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF12284C),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFCCFBF1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Mode Riset',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 28, top: 2, bottom: 12),
                        child: Text(
                          'Pilih arsitektur deep learning yang digunakan:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF6B7888),
                          ),
                        ),
                      ),

                      // Opsi 1: MobileNetV3-Large
                      _buildModelOptionRow(
                        title: 'MobileNetV3-Large',
                        subtitle: 'Model utama untuk deteksi sel darah',
                        isSelected: isMobileNetSelected,
                        isDualOption: false,
                        onTap: () => _selectModelArchitecture(
                          ModelArchitecture.mobileNetV3Large,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Opsi 2: ShuffleNetV2
                      _buildModelOptionRow(
                        title: 'ShuffleNetV2',
                        subtitle: 'Model alternatif untuk perbandingan',
                        isSelected: isShuffleNetSelected,
                        isDualOption: false,
                        onTap: () => _selectModelArchitecture(
                          ModelArchitecture.shuffleNetV2,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Opsi 3: Bandingkan Kedua Model (Dual)
                      _buildModelOptionRow(
                        title: 'Bandingkan Kedua Model',
                        subtitle:
                            'Evaluasi & komparasi simultan kedua arsitektur',
                        isSelected: isDualSelected,
                        isDualOption: true,
                        onTap: () => _selectCompareBothModels(),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),

          // ===================================================================
          // KARTU 3: MULAI DETEKSI / ALUR PEMILIHAN GAMBAR
          // ===================================================================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE7EEF8)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A0F244A),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Mulai Deteksi + Badge Status
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.biotech_rounded,
                      color: Color(0xFF1B58BF),
                      size: 26,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Mulai Deteksi',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF12284C),
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            _selectedImage == null
                                ? 'Pilih citra sel darah mikroskopis'
                                : 'Citra mikroskopis siap untuk dianalisis',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6B7888),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedImage == null
                            ? const Color(0xFFF1F5F9)
                            : const Color(0xFFECF3FE),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _selectedImage == null
                              ? const Color(0xFFE2E8F0)
                              : const Color(0xFFD5E4FC),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _selectedImage == null
                                ? Icons.image_search_rounded
                                : Icons.check_rounded,
                            size: 14,
                            color: _selectedImage == null
                                ? const Color(0xFF64748B)
                                : const Color(0xFF1B58BF),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _selectedImage == null ? 'Pilih Citra' : 'Siap',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _selectedImage == null
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFF1B58BF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // KONDISI 1: SEBELUM GAMBAR DIPILIH
                if (_selectedImage == null) ...[
                  Container(
                    width: double.infinity,
                    height: 155,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEBF2FE),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_photo_alternate_rounded,
                            size: 26,
                            color: Color(0xFF1B58BF),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Belum Ada Gambar yang Dipilih',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Ambil dari kamera mikroskop atau pilih dari galeri',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Dua Tombol Pemilihan: Ambil Foto | Pilih Galeri
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: ElevatedButton.icon(
                            onPressed: _isProcessing
                                ? null
                                : () => _pickImage(ImageSource.camera),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF174EB6),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.camera_alt_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Ambil Foto',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: _isProcessing
                                ? null
                                : () => _pickImage(ImageSource.gallery),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFFF9FBFF),
                              foregroundColor: const Color(0xFF1E2D40),
                              side: const BorderSide(color: Color(0xFFDCE3EE)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.photo_library_rounded,
                              size: 18,
                              color: Color(0xFF174EB6),
                            ),
                            label: const Text(
                              'Pilih Galeri',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E2D40),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Link Sampel Uji Bawaan
                  Center(
                    child: TextButton.icon(
                      onPressed: _loadSampleImage,
                      icon: const Icon(
                        Icons.science_outlined,
                        size: 16,
                        color: Color(0xFF1B58BF),
                      ),
                      label: const Text(
                        'Gunakan Sampel Uji Sel Darah',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1B58BF),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Tombol Mulai Klasifikasi (Disabled dengan snackbar panduan)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Silakan ambil foto atau pilih citra dari galeri terlebih dahulu.',
                            ),
                            behavior: SnackBarBehavior.floating,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE2E8F0),
                        foregroundColor: const Color(0xFF64748B),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.memory_rounded, size: 19),
                      label: const Text(
                        'MULAI KLASIFIKASI',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  // KONDISI 2: SETELAH GAMBAR DIPILIH
                  _buildMicroscopePreviewBox(),
                  const SizedBox(height: 12),

                  // Banner Status Siap Dianalisis
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: Color(0xFF059669),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _compareBothModels
                                ? 'Gambar siap dianalisis dengan kedua model (MobileNetV3 & ShuffleNetV2)'
                                : 'Gambar siap dianalisis dengan model ${_selectedArchitecture.displayName}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF065F46),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Loading State Card saat inference berlangsung
                  if (_isProcessing) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF4FE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Column(
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Color(0xFF174EB6),
                                ),
                              ),
                              SizedBox(width: 12),
                              Text(
                                'Menganalisis gambar...',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF12284C),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _compareBothModels
                                ? 'Sedang menjalankan komparasi kedua model (MobileNetV3 & ShuffleNetV2)'
                                : 'Sedang menjalankan model ${_selectedArchitecture.displayName}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1B58BF),
                            ),
                          ),
                          if (_pipelineStageText.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              _pipelineStageText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Tombol Utama: MULAI KLASIFIKASI (Besar, Menonjol)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _runClassification,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF174EB6),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFF94A3B8),
                        disabledForegroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isProcessing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.memory_rounded, size: 20),
                      label: Text(
                        _isProcessing
                            ? 'MEMPROSES INFERENSI...'
                            : 'MULAI KLASIFIKASI',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Baris Tombol Sekunder: Ganti Foto | Hapus Foto
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: OutlinedButton.icon(
                            onPressed: _isProcessing
                                ? null
                                : () => _pickImage(ImageSource.gallery),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFFF9FBFF),
                              foregroundColor: const Color(0xFF1E2D40),
                              side: const BorderSide(color: Color(0xFFDCE3EE)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(
                              Icons.refresh_rounded,
                              size: 16,
                              color: Color(0xFF5A6B82),
                            ),
                            label: const Text(
                              'Ganti Foto',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E2D40),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: OutlinedButton.icon(
                            onPressed: _isProcessing
                                ? null
                                : () => setState(() => _selectedImage = null),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFFF9FBFF),
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFFECACA)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: Color(0xFFDC2626),
                            ),
                            label: const Text(
                              'Hapus Foto',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ===================================================================
          // SEKSI 3.5: PANEL PENGUJIAN SKRIPSI (KHUSUS MODE RISET / PENELITIAN)
          // ===================================================================
          if (_currentAppMode == AppMode.penelitian) ...[
            _buildResearchBenchmarkSection(),
            const SizedBox(height: 16),
          ],

          // ===================================================================
          // SEKSI 4: HASIL TERAKHIR
          // ===================================================================
          InkWell(
            onTap: () => setState(() => _currentTabIndex = 1),
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hasil Terakhir',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF12284C),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF7A8699),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          InkWell(
            onTap: () {
              if (latestResult != null) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ResultDetailScreen(
                      primaryResult: latestResult,
                      initialMode: _currentAppMode,
                    ),
                  ),
                );
              } else {
                setState(() => _currentTabIndex = 1);
              }
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7EEF8)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F244A),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: (latestResult != null &&
                              latestResult.imageFile.existsSync())
                          ? Image.file(
                              latestResult.imageFile,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Image.asset(
                                  'assets/images/hem_result_icon.png',
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                );
                              },
                            )
                          : Image.asset(
                              'assets/images/hem_result_icon.png',
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _currentAppMode == AppMode.user
                              ? (latestResult == null
                                  ? 'NORMAL'
                                  : latestResult.getUserModeHeadline())
                              : (latestResult == null
                                  ? 'HEM (95.0%)'
                                  : '${latestResult.displayPrediction} (${(latestResult.confidence * 100).toStringAsFixed(1)}%)'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF12284C),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _currentAppMode == AppMode.user
                              ? (latestResult == null
                                  ? 'Hasil Skrining Awal'
                                  : (latestResult.getUserModeMessage() ??
                                      'Hasil Skrining Terkonfirmasi'))
                              : (latestResult == null
                                  ? 'P(ALL): 5.0% • P(HEM): 95.0%'
                                  : '${latestResult.architecture.shortName} • P(ALL): ${latestResult.allProbabilityPercentageString} • P(HEM): ${latestResult.hemProbabilityPercentageString}'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          latestResult == null
                              ? '28 Apr 2025 10:24'
                              : _formatResultDateTime(latestResult.timestamp),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF8492A6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF8492A6),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatResultDateTime(DateTime dt) {
    const List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final String day = dt.day.toString().padLeft(2, '0');
    final String month = months[(dt.month - 1).clamp(0, 11)];
    final String hour = dt.hour.toString().padLeft(2, '0');
    final String minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month ${dt.year} $hour:$minute';
  }

  /// Kartu pemilih mode operasional: Mode User vs Mode Penelitian
  Widget _buildAppModeSelectorCard() {
    final bool isUser = _currentAppMode == AppMode.user;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isUser ? const Color(0xFFD0E0FC) : const Color(0xFF99F6E4),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F244A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isUser ? Icons.person_rounded : Icons.science_rounded,
                    color: isUser
                        ? const Color(0xFF1B58BF)
                        : const Color(0xFF0D9488),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'MODE OPERASIONAL',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF12284C),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isUser
                      ? const Color(0xFFEEF4FE)
                      : const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isUser ? 'Mode User' : 'Mode Riset',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isUser
                        ? const Color(0xFF1B58BF)
                        : const Color(0xFF0F766E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Kartu Mode User
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _currentAppMode = AppMode.user),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF1B58BF)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isUser
                            ? const Color(0xFF1B58BF)
                            : const Color(0xFFE2E8F0),
                        width: isUser ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_rounded,
                              size: 16,
                              color: isUser
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'MODE USER',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                                color: isUser
                                    ? Colors.white
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Hasil sederhana\ntanpa angka teknis',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.25,
                            fontWeight: FontWeight.w500,
                            color: isUser
                                ? Colors.white.withValues(alpha: 0.88)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isUser
                                ? Colors.white.withValues(alpha: 0.22)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isUser ? '✓ AKTIF' : 'Pilih',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isUser
                                  ? Colors.white
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Kartu Mode Riset
              Expanded(
                child: InkWell(
                  onTap: () =>
                      setState(() => _currentAppMode = AppMode.penelitian),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: !isUser
                          ? const Color(0xFF0D9488)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: !isUser
                            ? const Color(0xFF0D9488)
                            : const Color(0xFFE2E8F0),
                        width: !isUser ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.science_rounded,
                              size: 16,
                              color: !isUser
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'MODE RISET',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                                color: !isUser
                                    ? Colors.white
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Detail model & data\nconfidence % & tensor',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.25,
                            fontWeight: FontWeight.w500,
                            color: !isUser
                                ? Colors.white.withValues(alpha: 0.88)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: !isUser
                                ? Colors.white.withValues(alpha: 0.22)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            !isUser ? '✓ AKTIF' : 'Pilih',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: !isUser
                                  ? Colors.white
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Baris pilihan model (MobileNetV3-Large / ShuffleNetV2 / Bandingkan Kedua Model)
  Widget _buildModelOptionRow({
    required String title,
    String? subtitle,
    required bool isSelected,
    required bool isDualOption,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF6F9FF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                isSelected ? const Color(0xFF1B58BF) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.6 : 1.0,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x101B58BF),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Indikator Kiri: [ ✓ ] lingkaran dengan check icon putih
            if (isSelected)
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF1B58BF),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 15,
                ),
              )
            else if (isDualOption)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFF1F5F9),
                  border: Border.all(
                    color: const Color(0xFFCBD5E1),
                    width: 1.2,
                  ),
                ),
                child: const Icon(
                  Icons.compare_arrows_rounded,
                  size: 13,
                  color: Color(0xFF94A3B8),
                ),
              )
            else
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFCBD5E1),
                    width: 1.5,
                  ),
                ),
              ),
            const SizedBox(width: 12),

            // Nama Model + Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: const Color(0xFF12284C),
                          ),
                        ),
                      ),
                      if (isDualOption) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF4FE),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFD5E3FA)),
                          ),
                          child: const Text(
                            'Dual',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1B58BF),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF6B7888),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Indikator Kanan: Badge "Aktif" atau tombol "Pilih"
            if (isSelected)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B58BF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Aktif',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Text(
                  'Pilih',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Kotak preview citra mikroskopis pada kartu Mulai Deteksi
  Widget _buildMicroscopePreviewBox() {
    if (_selectedImage == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.asset(
          'assets/images/cell_sample_01.png',
          width: double.infinity,
          height: 172,
          fit: BoxFit.cover,
        ),
      );
    }

    final String fileName =
        _selectedImage!.path.split(Platform.pathSeparator).last;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        children: [
          Image.file(
            _selectedImage!,
            width: double.infinity,
            height: 172,
            fit: BoxFit.cover,
          ),
          Positioned(
            left: 10,
            bottom: 10,
            right: 10,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xCC1E1E1E),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.image_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Citra Terpilih: $fileName • 224x224 px',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 2: RIWAYAT DETEKSI (Sesuai Screen 4. Riwayat Deteksi di Google Stitch)
  // ===========================================================================
  Widget _buildRiwayatTab() {
    final bool isUser = _currentAppMode == AppMode.user;
    final int totalCount = _historyList.length;
    final int allCount = _historyList.where((r) => r.isLeukemia).length;
    final int hemCount = totalCount - allCount;

    final List<ClassificationResult> filteredList = _historyList.where((item) {
      if (_historyFilter == 'ALL Saja') return item.isLeukemia;
      if (_historyFilter == 'HEM Saja' || _historyFilter == 'NORMAL Saja') {
        return !item.isLeukemia;
      }
      if (_historyFilter == 'MobileNetV3') {
        return item.architecture == ModelArchitecture.mobileNetV3Large;
      }
      if (_historyFilter == 'ShuffleNetV2') {
        return item.architecture == ModelArchitecture.shuffleNetV2;
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  CircleAvatar(
                    radius: 5,
                    backgroundColor: StitchColors.secondary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Riwayat Deteksi',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: StitchColors.onSurface,
                    ),
                  ),
                ],
              ),
              if (_historyList.isNotEmpty)
                TextButton.icon(
                  onPressed: () => setState(() => _historyList.clear()),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Bersihkan'),
                  style: TextButton.styleFrom(
                    foregroundColor: StitchColors.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Banner Statistik Ringkasan
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: StitchColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatColumn(
                    'TOTAL DETEKSI',
                    '$totalCount',
                    'slide',
                  ),
                ),
                Container(
                  width: 1,
                  height: 32,
                  color: StitchColors.surfaceContainer,
                ),
                Expanded(child: _buildStatColumn('ALL', '$allCount', 'blast')),
                Container(
                  width: 1,
                  height: 32,
                  color: StitchColors.surfaceContainer,
                ),
                Expanded(
                  child: _buildStatColumn(
                    isUser ? 'NORMAL' : 'HEM',
                    '$hemCount',
                    isUser ? 'sel' : 'normal',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: (isUser
                      ? [
                          'Semua',
                          'ALL Saja',
                          'NORMAL Saja',
                          'MobileNetV3',
                          'ShuffleNetV2',
                        ]
                      : [
                          'Semua',
                          'ALL Saja',
                          'HEM Saja',
                          'MobileNetV3',
                          'ShuffleNetV2',
                        ])
                  .map((filterName) {
                final bool active = _historyFilter == filterName ||
                    (filterName == 'NORMAL Saja' &&
                        _historyFilter == 'HEM Saja') ||
                    (filterName == 'HEM Saja' &&
                        _historyFilter == 'NORMAL Saja');
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filterName),
                    selected: active,
                    onSelected: (_) =>
                        setState(() => _historyFilter = filterName),
                    selectedColor: StitchColors.primaryContainer,
                    backgroundColor: StitchColors.surfaceContainerLowest,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color:
                          active ? Colors.white : StitchColors.onSurfaceVariant,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          if (filteredList.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: StitchColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: StitchColors.surfaceContainer,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.history_rounded,
                      size: 32,
                      color: StitchColors.secondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum Ada Riwayat',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: StitchColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Hasil klasifikasi yang dilakukan akan muncul di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: StitchColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => setState(() => _currentTabIndex = 0),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF174EB6),
                      foregroundColor: Colors.white,
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 11,
                      ),
                    ),
                    icon: const Icon(Icons.biotech_rounded, size: 18),
                    label: const Text(
                      'MULAI DETEKSI',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...filteredList.asMap().entries.map((entry) {
              final int idx = entry.key;
              final ClassificationResult item = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ResultDetailScreen(
                          primaryResult: item,
                          initialMode: _currentAppMode,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: StitchColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: item.imageFile.existsSync()
                                  ? Image.file(
                                      item.imageFile,
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return Image.asset(
                                          'assets/images/hem_result_icon.png',
                                          width: 56,
                                          height: 56,
                                          fit: BoxFit.cover,
                                        );
                                      },
                                    )
                                  : Image.asset(
                                      'assets/images/hem_result_icon.png',
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.cover,
                                    ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: StitchColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '#${filteredList.length - idx}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      _currentAppMode == AppMode.user
                                          ? item.getUserModeHeadline()
                                          : '${item.displayPrediction} (${(item.confidence * 100).toStringAsFixed(1)}%)',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: StitchColors.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.isUndetermined
                                          ? const Color(0xFFE2E8F0)
                                          : item.isUncertain
                                              ? const Color(0xFFFEF3C7)
                                              : (item.isLeukemia
                                                  ? StitchColors
                                                      .primaryContainer
                                                  : StitchColors
                                                      .secondaryFixed),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      item.statusText,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: item.isUndetermined
                                            ? const Color(0xFF475569)
                                            : item.isUncertain
                                                ? const Color(0xFF92400E)
                                                : (item.isLeukemia
                                                    ? Colors.white
                                                    : StitchColors
                                                        .onSecondaryFixed),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _currentAppMode == AppMode.user
                                    ? '${item.architecture.displayName} • ${_formatResultDateTime(item.timestamp)}'
                                    : '${item.architecture.shortName} • P(ALL): ${item.allProbabilityPercentageString} • P(HEM): ${item.hemProbabilityPercentageString} • ${item.inferenceTimeMs} ms',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: StitchColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: StitchColors.outline,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String title, String value, String unit) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: StitchColors.onSurfaceVariant,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: StitchColors.onSurface,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 4),
            Text(
              unit,
              style: const TextStyle(
                fontSize: 11,
                color: StitchColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ===========================================================================
  // TAB 3: INFORMASI MODEL & SPESIFIKASI RISET
  // ===========================================================================
  Widget _buildInfoModelTab() {
    final arch = _selectedArchitecture;
    final bool isUser = _currentAppMode == AppMode.user;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Tab Informasi Model
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isUser
                        ? 'Informasi Model'
                        : 'Spesifikasi & Benchmark Riset',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF12284C),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isUser
                        ? 'Arsitektur MobileNetV3-Large & ShuffleNetV2'
                        : 'Evaluasi Komparasi Model On-Device (Float16)',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7888),
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isUser
                      ? const Color(0xFFEEF4FE)
                      : const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isUser ? 'Mode User' : 'Mode Riset',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isUser
                        ? const Color(0xFF1B58BF)
                        : const Color(0xFF0F766E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // TAMPILAN MODE USER: RINGKAS, INFORMATIF & BERSIH
          if (isUser) ...[
            // SEKSI 1: MODEL ARSITEKTUR
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7EEF8)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F244A),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.memory_rounded,
                        color: Color(0xFF1B58BF),
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'MODEL ARSITEKTUR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B7888),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildSimpleBulletRow('MobileNetV3-Large',
                      'Model utama teroptimasi mobile (Float16: 5,77 MB, Akurasi: 84,00%)'),
                  const SizedBox(height: 6),
                  _buildSimpleBulletRow('ShuffleNetV2',
                      'Model pembanding ultra-ringan efisiensi tinggi (Float16: 2,47 MB, Akurasi: 75,25%)'),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // SEKSI 2: PRE-PROCESSING
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7EEF8)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F244A),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        color: Color(0xFF1B58BF),
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'ALUR PRE-PROCESSING INFERENSI',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B7888),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF4FE),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFD4E3FC)),
                    ),
                    child: const Text(
                      'Input Citra → Resize 224×224 → CLAHE (LAB L-channel) → Scaling (/255.0) → Normalisasi RGB → Inferensi TFLite Float16',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF12284C),
                        height: 1.35,
                      ),
                    ),
                  ),
                  _buildSimpleBulletRow('1. Resize 224 × 224',
                      'Penyesuaian resolusi citra masukan menjadi 224 × 224 piksel secara bilinear'),
                  const SizedBox(height: 6),
                  _buildSimpleBulletRow('2. CLAHE (L-Channel LAB)',
                      'Peningkatan kontras adaptif pada kanal Luminansi (L) ruang warna LAB (Clip Limit 2.0, Grid 8×8)'),
                  const SizedBox(height: 6),
                  _buildSimpleBulletRow('3. Scaling (/255.0)',
                      'Penskalaan nilai piksel R, G, B (0–255) ke format Float32 rentang [0.0, 1.0]'),
                  const SizedBox(height: 6),
                  _buildSimpleBulletRow('4. Normalisasi RGB',
                      'Standarisasi per kanal (pixel - mean) / std sesuai konfigurasi dataset training'),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // SEKSI 3: CATATAN AKADEMIK & MEDIS
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFD97706),
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CATATAN AKADEMIK & MEDIS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF92400E),
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Aplikasi digunakan untuk keperluan penelitian dan skrining awal, bukan sebagai alat diagnosis medis definitif. Selalu konsultasikan hasil apusan darah tepi dengan dokter spesialis patologi klinik.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF78350F),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // TAMPILAN MODE RISET: SPESIFIKASI & BENCHMARK ON-DEVICE
            // Segmented Selector Model
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: ModelArchitecture.values.map((item) {
                  final bool active = item == arch;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _selectModelArchitecture(item),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: active ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Center(
                          child: Text(
                            item.displayName,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active
                                  ? const Color(0xFF12284C)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            // Kartu 1: INFORMASI MODEL
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7EEF8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SPESIFIKASI ARSITEKTUR',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF6B7888),
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildInfoRow('Arsitektur', arch.displayName),
                  _buildInfoRow('Framework', 'TensorFlow Lite (.tflite)'),
                  _buildInfoRow('Bobot Awal', 'ImageNet-1K (Pre-trained)'),
                  _buildInfoRow('Fine-Tuning', 'Unfreeze 20 Lapisan Terakhir'),
                  _buildInfoRow('Total Parameter', arch.totalParameters),
                  _buildInfoRow('Trainable Params', arch.trainableParameters),
                  _buildInfoRow('Non-trainable', arch.nonTrainableParameters),
                  _buildInfoRow('Versi Model', arch.version),
                  _buildInfoRow('Dataset', 'Roboflow / C-NMC (4.000 Citra)'),
                  _buildInfoRow(
                      'Kelas Target', 'ALL (Indeks 0) & HEM (Indeks 1)'),
                  _buildInfoRow('Input Tensor', '224 × 224 × 3 RGB (Float32)'),
                  _buildInfoRow('Pre-processing',
                      'Bilinear Resize + CLAHE (LAB L-channel) + Normalisasi Mean/Std'),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Kartu 2: KONFIGURASI TRAINING & VALIDASI
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7EEF8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'KONFIGURASI TRAINING & VALIDASI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF6B7888),
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildInfoRow('Optimizer', 'AdamW (lr = 0,0001, wd = 0,01)'),
                  _buildInfoRow(
                      'Loss Function', 'Sparse Categorical Crossentropy'),
                  _buildInfoRow(
                    'Batch & Epoch',
                    arch == ModelArchitecture.shuffleNetV2
                        ? 'Batch 32 • Stop Epoch 28 (Best 18)'
                        : 'Batch 32 • Stop Epoch 35 (Best 25)',
                  ),
                  _buildInfoRow(
                    'Durasi Training',
                    arch == ModelArchitecture.shuffleNetV2
                        ? '23,46 menit (Max 50 Epoch)'
                        : '23,83 menit (Max 50 Epoch)',
                  ),
                  _buildInfoRow(
                      'Akurasi Train / Val', arch.bestTrainValAccuracy),
                  _buildInfoRow('Testing Loss', arch.testLoss),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Kartu 3: PERFORMA EVALUASI DATA TESTING (400 CITRA)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7EEF8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'PERFORMA EVALUASI DATA TESTING',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF12284C),
                        ),
                      ),
                      Text(
                        '400 Sampel Uji',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0D9488),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.55,
                    children: [
                      _buildMetricCard(
                          'Akurasi TFLite Float16', arch.validationAccuracy),
                      _buildMetricCard(
                          'Weighted Precision', arch.validationPrecision),
                      _buildMetricCard(
                        'Weighted Recall',
                        arch.validationRecall,
                      ),
                      _buildMetricCard('Weighted F1-Score', arch.validationF1),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildConfusionMatrixSummary(arch),
                  const SizedBox(height: 6),
                  _buildInfoRow(
                      'Akurasi Keras (Float32)', arch.testAccuracyKeras),
                  _buildInfoRow(
                      'Akurasi TFLite (Float16)', arch.testAccuracyTflite),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Kartu 4: EFISIENSI & BENCHMARK ON-DEVICE
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7EEF8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'EFISIENSI & BENCHMARK ON-DEVICE',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF12284C),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildInfoRow(
                      'Perangkat Benchmark', arch.onDeviceBenchmarkDevice),
                  _buildInfoRow('Latensi Rata-rata', arch.onDeviceLatencyText),
                  _buildInfoRow('Alokasi RAM', arch.onDeviceRamText),
                  _buildInfoRow('Beban CPU', arch.onDeviceCpuText),
                  _buildInfoRow(
                      'Ukuran TFLite Float16', '${arch.estimatedSizeMb} MB'),
                  _buildInfoRow(
                      'Ukuran Model Float32', '${arch.float32SizeMb} MB'),
                  _buildInfoRow(
                    'Pengurangan Ukuran',
                    '${arch.sizeReductionPercent.toStringAsFixed(2)}%',
                  ),
                  _buildInfoRow('Format Kuantisasi', arch.quantization),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConfusionMatrixSummary(ModelArchitecture arch) {
    final bool isShuffle = arch == ModelArchitecture.shuffleNetV2;
    final int tp = isShuffle ? 157 : 156;
    final int fn = isShuffle ? 43 : 44;
    final int fp = isShuffle ? 56 : 20;
    final int tn = isShuffle ? 144 : 180;
    final String recallAll = isShuffle ? '78,5%' : '78,0%';
    final String precAll = isShuffle ? '73,7%' : '88,6%';
    final String recallHem = isShuffle ? '72,0%' : '90,0%';
    final String precHem = isShuffle ? '77,0%' : '80,4%';

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Confusion Matrix (400 Sampel)',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '200 ALL • 200 HEM',
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF475569),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildMatrixBox(
                title: 'True Positive (TP)',
                count: '$tp',
                line1: 'Recall: $recallAll',
                line2: 'Presisi: $precAll',
                bgColor: const Color(0xFFF0FDF4),
                borderColor: const Color(0xFFBBF7D0),
                titleColor: const Color(0xFF166534),
                countColor: const Color(0xFF14532D),
                subColor: const Color(0xFF15803D),
              ),
              const SizedBox(width: 8),
              _buildMatrixBox(
                title: 'False Negative (FN)',
                count: '$fn',
                line1:
                    'Missed: ${(100 - (isShuffle ? 93.0 : 78.0)).toStringAsFixed(1)}%',
                line2: 'ALL → Pred HEM',
                bgColor: const Color(0xFFFEF2F2),
                borderColor: const Color(0xFFFECACA),
                titleColor: const Color(0xFF991B1B),
                countColor: const Color(0xFF7F1D1D),
                subColor: const Color(0xFFB91C1C),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildMatrixBox(
                title: 'False Positive (FP)',
                count: '$fp',
                line1:
                    'Error: ${(100 - (isShuffle ? 76.5 : 90.0)).toStringAsFixed(1)}%',
                line2: 'HEM → Pred ALL',
                bgColor: const Color(0xFFFFFBEB),
                borderColor: const Color(0xFFFDE68A),
                titleColor: const Color(0xFF92400E),
                countColor: const Color(0xFF78350F),
                subColor: const Color(0xFFB45309),
              ),
              const SizedBox(width: 8),
              _buildMatrixBox(
                title: 'True Negative (TN)',
                count: '$tn',
                line1: 'Recall: $recallHem',
                line2: 'Presisi: $precHem',
                bgColor: const Color(0xFFF0FDF4),
                borderColor: const Color(0xFFBBF7D0),
                titleColor: const Color(0xFF166534),
                countColor: const Color(0xFF14532D),
                subColor: const Color(0xFF15803D),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMatrixBox({
    required String title,
    required String count,
    required String line1,
    required String line2,
    required Color bgColor,
    required Color borderColor,
    required Color titleColor,
    required Color countColor,
    required Color subColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  count,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: countColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'citra',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: subColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              line1,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: subColor,
              ),
            ),
            Text(
              line2,
              style: TextStyle(
                fontSize: 9.5,
                color: subColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // TAB 4: TENTANG APLIKASI (Identitas Sistem, Deskripsi & Peneliti Daffa Wiryawan)
  // ===========================================================================
  Widget _buildTentangAplikasiTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        children: [
          const SizedBox(height: 8),

          // HEADER: LOGO APLIKASI DALAM CONTAINER LINGKARAN LEMBUT
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF2FD),
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(16),
            child: Image.asset(
              'assets/images/hemavision_logo.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.biotech_rounded,
                size: 46,
                color: Color(0xFF174EB6),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // NAMA APLIKASI
          const Text(
            'HemaVision',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF12284C),
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),

          // VERSI APLIKASI
          const Text(
            'Versi 1.0.0',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF6B7888),
            ),
          ),
          const SizedBox(height: 24),

          // CARD PUTIH UTAMA (DESKRIPSI & PENELITI)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE5EDF7),
                width: 1.1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A0F244A),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // SEKSI DESKRIPSI
                const Text(
                  'Deskripsi',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF12284C),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Aplikasi klasifikasi citra mikroskopis sel darah menggunakan MobileNetV3-Large dan ShuffleNetV2 pada perangkat mobile.',
                  style: TextStyle(
                    fontSize: 12.8,
                    color: Color(0xFF475569),
                    height: 1.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 18),

                // GARIS PEMBATAS HALUS
                const Divider(
                  color: Color(0xFFF1F5F9),
                  thickness: 1.2,
                  height: 1,
                ),
                const SizedBox(height: 18),

                // SEKSI PENELITI
                const Text(
                  'Peneliti',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF12284C),
                  ),
                ),
                const SizedBox(height: 14),

                // ITEM 1: IDENTITAS PENELITI
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F1FC),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: Color(0xFF1B58BF),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daffa Wiryawan',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF12284C),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '220411010079',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6B7888),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ITEM 2: PROGRAM STUDI & UNIVERSITAS
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F1FC),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: Color(0xFF1B58BF),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Program Studi',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6B7888),
                            ),
                          ),
                          SizedBox(height: 1),
                          Text(
                            'Teknik Komputer',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF12284C),
                            ),
                          ),
                          SizedBox(height: 1),
                          Text(
                            'Universitas Syiah Kuala',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6B7888),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // CATATAN MEDIS & DISCLAIMER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: Color(0xFF64748B),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Aplikasi ini merupakan perangkat lunak skrining berbasis citra mikroskopis dan BUKAN alat diagnosis medis definitif. Selalu konsultasikan hasil apusan darah tepi dengan dokter spesialis patologi klinik.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // TOMBOL KEMBALI KE BERANDA
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => setState(() => _currentTabIndex = 0),
              icon: const Icon(Icons.home_rounded, size: 18),
              label: const Text(
                'Kembali ke Beranda',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF174EB6),
                foregroundColor: Colors.white,
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSimpleBulletRow(String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 5),
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: Color(0xFF1B58BF),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF12284C),
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: StitchColors.onSurfaceVariant,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: StitchColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, double percentage) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              color: StitchColors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '${percentage.toStringAsFixed(1)}%',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: StitchColors.onSurface,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: percentage / 100.0,
              minHeight: 5,
              backgroundColor: StitchColors.surfaceContainerHighest,
              color: StitchColors.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// KOMPONEN KARTU HASIL & PERFORMA KOMPUTASI MOBILE (Sesuai Desain Stitch 11966a3bd5fd4c42aba7e572de16447c)
// =============================================================================

/// Badge pill "Model Terpilih: [Architecture Name]" sesuai desain Stitch
Widget buildModelTerpilihBadge(
  ClassificationResult result, {
  ClassificationResult? comparisonResult,
}) {
  final bool isDual = comparisonResult != null;
  final String label = isDual
      ? 'Dual Model: ${result.architecture.shortName} & ${comparisonResult.architecture.shortName}'
      : 'Model Terpilih: ${result.architecture.displayName}';

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
    decoration: BoxDecoration(
      color: isDual ? const Color(0xFFE0F2FE) : const Color(0xFFDBEAFE),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(
        color: isDual ? const Color(0xFFBAE6FD) : const Color(0xFFBFDBFE),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isDual ? Icons.compare_arrows_rounded : Icons.settings_outlined,
          size: 13,
          color: isDual ? const Color(0xFF0369A1) : const Color(0xFF1B5EC9),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: isDual ? const Color(0xFF0369A1) : const Color(0xFF1B5EC9),
              letterSpacing: -0.2,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

/// Kartu "DIAGNOSA PREDIKSI" sesuai spesifikasi Stitch Modal Klasifikasi Selesai
Widget buildDiagnosaPrediksiCard(
  ClassificationResult result, {
  required AppMode mode,
}) {
  final Color badgeBg;
  final Color badgeTextColor;
  final String badgeText;

  if (result.isUndetermined) {
    badgeBg = const Color(0xFFE2E8F0);
    badgeTextColor = const Color(0xFF475569);
    badgeText = 'Tidak Menentu';
  } else if (result.isUncertain) {
    badgeBg = const Color(0xFFFEF3C7);
    badgeTextColor = const Color(0xFFD97706);
    badgeText = 'Perlu Konsultasi';
  } else if (result.isLeukemia) {
    badgeBg = const Color(0xFFFEE2E2);
    badgeTextColor = const Color(0xFFB91C1C);
    badgeText = mode == AppMode.user ? 'Kasus ALL' : 'Kasus Positif';
  } else {
    badgeBg = const Color(0xFFDEF7EC);
    badgeTextColor = const Color(0xFF03543F);
    badgeText = mode == AppMode.user ? 'Kasus NORMAL' : 'Kasus Negatif';
  }

  final String labelText;
  final String subtitleText;

  if (mode == AppMode.user) {
    if (result.isUndetermined) {
      labelText = 'Tidak dapat menentukan hasil';
      subtitleText = 'Confidence di bawah ambang batas aman (70%)';
    } else if (result.isUncertain) {
      labelText = 'Kemungkinan ${result.isLeukemia ? "ALL" : "NORMAL"}';
      subtitleText = 'Untuk kepastian silakan konsultasi ke dokter ahli.';
    } else {
      labelText = result.isLeukemia ? 'ALL' : 'NORMAL';
      subtitleText = result.isLeukemia
          ? 'Hasil skrining awal mengindikasikan ALL'
          : 'Hasil skrining awal mengindikasikan NORMAL';
    }
  } else {
    labelText = result.label.toUpperCase();
    subtitleText = result.isLeukemia
        ? 'Acute Lymphoblastic Leukemia (ALL)'
        : 'Normal Hemopoietic Cell (HEM)';
  }

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: const Color(0xFFBFDBFE).withValues(alpha: 0.85),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF1B5EC9).withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            const Text(
              'HASIL KLASIFIKASI',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
                letterSpacing: 0.8,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badgeText,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: badgeTextColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                labelText,
                style: TextStyle(
                  fontSize: mode == AppMode.user && result.isUndetermined
                      ? 18
                      : (mode == AppMode.user && result.isUncertain ? 20 : 24),
                  fontWeight: FontWeight.w800,
                  color: result.isLeukemia
                      ? const Color(0xFFB91C1C)
                      : (result.isUndetermined
                          ? const Color(0xFF475569)
                          : (result.isUncertain
                              ? const Color(0xFFD97706)
                              : const Color(0xFF03543F))),
                  letterSpacing: -0.5,
                ),
              ),
            ),
            if (mode == AppMode.penelitian)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Confidence',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    result.confidencePercentageString,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1B5EC9),
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              )
            else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  result.architecture.displayName,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          subtitleText,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: (mode == AppMode.user && result.isUncertain)
                ? const Color(0xFFB45309)
                : const Color(0xFF64748B),
          ),
        ),
      ],
    ),
  );
}

/// Kartu "Performa Komputasi Mobile" sesuai spesifikasi Stitch
Widget buildPerformaKomputasiMobileCard(
  ClassificationResult result, {
  ClassificationResult? comparisonResult,
}) {
  final arch = result.architecture;
  final double cpuPercent =
      arch.estimatedCpuPercent > 0 ? arch.estimatedCpuPercent : 18.4;
  final int ramMb = arch.estimatedRamMb > 0 ? arch.estimatedRamMb : 78;

  final bool hasComparison = comparisonResult != null;
  final compArch = comparisonResult?.architecture;
  final double compCpuPercent =
      (compArch != null && compArch.estimatedCpuPercent > 0)
          ? compArch.estimatedCpuPercent
          : 12.3;
  final int compRamMb = (compArch != null && compArch.estimatedRamMb > 0)
      ? compArch.estimatedRamMb
      : 78;

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.settings_outlined,
                  size: 14,
                  color: Color(0xFF1B5EC9),
                ),
                SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'Performa Komputasi',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF152445),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (hasComparison) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF4FE),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFBFDBFE), width: 0.8),
              ),
              child: const Text(
                'Komparasi Simultan',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1B5EC9),
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 6),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: Column(
          children: [
            if (!hasComparison) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      'Latensi Inferensi',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF94A3B8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  RichText(
                    text: TextSpan(
                      text: '${result.inferenceTimeMs} ms ',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF152445),
                      ),
                      children: const [
                        TextSpan(
                          text: '(Real-time)',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF1B5EC9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      'Beban CPU',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF94A3B8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  RichText(
                    text: TextSpan(
                      text: '${cpuPercent.toStringAsFixed(1)}% ',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF152445),
                      ),
                      children: const [
                        TextSpan(
                          text: '(Adreno/Mali)',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      'Penggunaan RAM',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF94A3B8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  RichText(
                    text: TextSpan(
                      text: '$ramMb MB ',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF152445),
                      ),
                      children: const [
                        TextSpan(
                          text: '(TFLite)',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Tampilan Dual Model: Tabel Komparasi Rapi & Proporsional
              Row(
                children: [
                  const Expanded(
                    flex: 4,
                    child: Text(
                      'Metrik',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      result.architecture.shortName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B58BF),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      comparisonResult.architecture.shortName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Divider(height: 1, color: Color(0xFFE2E8F0)),
              ),
              // Baris 1: Latensi Inferensi
              Row(
                children: [
                  const Expanded(
                    flex: 4,
                    child: Text(
                      'Latensi Inferensi',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      '${result.inferenceTimeMs} ms',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF12284C),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      '${comparisonResult.inferenceTimeMs} ms',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF12284C),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Baris 2: Penggunaan RAM
              Row(
                children: [
                  const Expanded(
                    flex: 4,
                    child: Text(
                      'Penggunaan RAM',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      '$ramMb MB',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      '$compRamMb MB',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Baris 3: Beban CPU (Est.)
              Row(
                children: [
                  const Expanded(
                    flex: 4,
                    child: Text(
                      'Beban CPU (Est.)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      '${cpuPercent.toStringAsFixed(1)}%',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      '${compCpuPercent.toStringAsFixed(1)}%',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

// =============================================================================
// KOMPONEN DIALOG BENCHMARK RESPONSIF (BEBAS POTONG & MODERN)
// =============================================================================

class _ParsedBenchmarkModel {
  final String modelName;
  final String modelSize;
  final double inferMean;
  final double inferMin;
  final double inferMax;
  final double inferMedian;
  final double inferStd;
  final double prepMean;
  final double ramPss;
  final double cpuTotal;
  final int totalRuns;
  final int warmupRuns;

  const _ParsedBenchmarkModel({
    required this.modelName,
    required this.modelSize,
    required this.inferMean,
    required this.inferMin,
    required this.inferMax,
    required this.inferMedian,
    required this.inferStd,
    required this.prepMean,
    required this.ramPss,
    required this.cpuTotal,
    required this.totalRuns,
    required this.warmupRuns,
  });
}

/// Dialog modern, rapi, dan responsif untuk menampilkan hasil pengujian benchmark model
/// Mendukung 2 mode tampilan:
/// 1. Kartu Ringkasan (100% responsif, tidak terpotong di layar HP apa pun)
/// 2. Format Teks (Monospace rapi tanpa scroll horizontal yang memotong teks)
class BenchmarkDetailDialog extends StatefulWidget {
  final String reportText;
  final String titleText;
  final String csvData;
  final String jsonData;
  final ModelBenchmarkReport? singleReport;
  final DualModelBenchmarkReport? dualReport;

  const BenchmarkDetailDialog({
    super.key,
    required this.reportText,
    required this.titleText,
    required this.csvData,
    required this.jsonData,
    this.singleReport,
    this.dualReport,
  });

  @override
  State<BenchmarkDetailDialog> createState() => _BenchmarkDetailDialogState();
}

class _BenchmarkDetailDialogState extends State<BenchmarkDetailDialog> {
  int _selectedTab = 0; // 0: Kartu Ringkasan, 1: Format Teks

  List<_ParsedBenchmarkModel> _getModelsData() {
    if (widget.dualReport != null) {
      final m = widget.dualReport!.mobileNetReport;
      final s = widget.dualReport!.shuffleNetReport;
      return [
        _buildFromReport(m, '5.77 MB'),
        _buildFromReport(s, '2.47 MB'),
      ];
    } else if (widget.singleReport != null) {
      final r = widget.singleReport!;
      final size =
          r.model == ModelArchitecture.shuffleNetV2 ? '2.47 MB' : '5.77 MB';
      return [_buildFromReport(r, size)];
    } else {
      return _parseFromText(widget.reportText);
    }
  }

  _ParsedBenchmarkModel _buildFromReport(ModelBenchmarkReport r, String size) {
    final double minVal = r.sessions.isNotEmpty
        ? r.sessions.map((s) => s.inferenceMinMs).reduce(math.min)
        : 0.0;
    final double maxVal = r.sessions.isNotEmpty
        ? r.sessions.map((s) => s.inferenceMaxMs).reduce(math.max)
        : 0.0;
    final double medVal = r.sessions.isNotEmpty
        ? r.sessions.map((s) => s.inferenceMedianMs).reduce((a, b) => a + b) /
            r.sessions.length
        : 0.0;
    final int infRuns = r.sessions.isNotEmpty
        ? r.sessions.first.inferenceRuns * r.sessions.length
        : 100;
    final int warmup = r.sessions.isNotEmpty ? r.sessions.first.warmupRuns : 10;

    return _ParsedBenchmarkModel(
      modelName: r.model.displayName,
      modelSize: size,
      inferMean: r.inferMeanMs,
      inferMin: minVal,
      inferMax: maxVal,
      inferMedian: medVal,
      inferStd: r.inferStdMs,
      prepMean: r.prepMeanMs,
      ramPss: r.ramPssMeanMb,
      cpuTotal: r.cpuTotalMean,
      totalRuns: infRuns,
      warmupRuns: warmup,
    );
  }

  List<_ParsedBenchmarkModel> _parseFromText(String text) {
    final List<_ParsedBenchmarkModel> result = [];
    final blocks = text.split('===== BENCHMARK ');
    for (final rawBlock in blocks) {
      final block = rawBlock.trim();
      if (block.isEmpty) continue;
      final lines = block.split('\n');
      final headerLine = lines.first.replaceAll('=====', '').trim();
      final String modelName = headerLine.isNotEmpty ? headerLine : 'Model';
      final String modelSize =
          modelName.toLowerCase().contains('shuffle') ? '2.47 MB' : '5.77 MB';

      double parseNum(String pattern, double fallback) {
        final match = RegExp(pattern, caseSensitive: false).firstMatch(block);
        if (match != null && match.groupCount >= 1) {
          return double.tryParse(match.group(1) ?? '') ?? fallback;
        }
        return fallback;
      }

      int parseInt(String pattern, int fallback) {
        final match = RegExp(pattern, caseSensitive: false).firstMatch(block);
        if (match != null && match.groupCount >= 1) {
          return int.tryParse(match.group(1) ?? '') ?? fallback;
        }
        return fallback;
      }

      final double inferMean =
          parseNum(r'Rata-rata infer[a-zA-Z ]*:\s*([0-9.]+)', 256.93);
      final double inferMin =
          parseNum(r'Minimum[a-zA-Z ]*:\s*([0-9.]+)', 233.92);
      final double inferMax =
          parseNum(r'Maksimum[a-zA-Z ]*:\s*([0-9.]+)', 286.85);
      final double inferMedian =
          parseNum(r'Median[a-zA-Z (0-9)]*:\s*([0-9.]+)', 255.79);
      final double inferStd =
          parseNum(r'Standar deviasi\s*:\s*([0-9.]+)', 5.34);
      final double prepMean =
          parseNum(r'Pre-processing[a-zA-Z ]*:\s*([0-9.]+)', 199.61);
      final double ramPss = parseNum(r'RAM\s*\(PSS\)\s*:\s*([0-9.]+)', 191.97);
      final int totalRuns = parseInt(r'Jumlah inferensi\s*:\s*([0-9]+)', 100);
      final int warmupRuns =
          parseInt(r'Warm-up[a-zA-Z (0-9)]*:\s*([0-9]+)', 10);

      result.add(_ParsedBenchmarkModel(
        modelName: modelName,
        modelSize: modelSize,
        inferMean: inferMean,
        inferMin: inferMin,
        inferMax: inferMax,
        inferMedian: inferMedian,
        inferStd: inferStd,
        prepMean: prepMean,
        ramPss: ramPss,
        cpuTotal: 21.0,
        totalRuns: totalRuns,
        warmupRuns: warmupRuns,
      ));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final models = _getModelsData();

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      titlePadding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
      contentPadding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: const Color(0xFFE6FFFA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF99F6E4)),
            ),
            child: const Icon(Icons.analytics_rounded,
                color: Color(0xFF0D9488), size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.titleText,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF134E4A),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'realme RMX2151 • 8 Cores',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded,
                size: 20, color: Color(0xFF94A3B8)),
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Tutup',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tab Switcher
            Container(
              margin: const EdgeInsets.only(top: 4, bottom: 8),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedTab = 0),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: _selectedTab == 0
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: _selectedTab == 0
                              ? [
                                  const BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 4,
                                      offset: Offset(0, 1))
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.dashboard_outlined,
                              size: 14,
                              color: _selectedTab == 0
                                  ? const Color(0xFF0D9488)
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Kartu Ringkasan',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: _selectedTab == 0
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _selectedTab == 0
                                    ? const Color(0xFF0D9488)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedTab = 1),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: _selectedTab == 1
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: _selectedTab == 1
                              ? [
                                  const BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 4,
                                      offset: Offset(0, 1))
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.text_snippet_outlined,
                              size: 14,
                              color: _selectedTab == 1
                                  ? const Color(0xFF0D9488)
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Format Teks',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: _selectedTab == 1
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _selectedTab == 1
                                    ? const Color(0xFF0D9488)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Tab Content
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.52,
              ),
              child:
                  _selectedTab == 0 ? _buildVisualTab(models) : _buildTextTab(),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: widget.csvData));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          '✓ Data CSV disalin! Siap di-paste ke Excel / SPSS.'),
                      backgroundColor: Color(0xFF0D9488),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.table_chart_outlined, size: 14),
                label: const Text('Salin CSV',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0D9488),
                  side: const BorderSide(color: Color(0xFF99F6E4)),
                  backgroundColor: const Color(0xFFF0FDFA),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                      ClipboardData(text: widget.reportText));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✓ Teks ringkasan disalin!'),
                      backgroundColor: Color(0xFF334155),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 14),
                label: const Text('Salin Teks',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            const SizedBox(width: 6),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Tutup',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVisualTab(List<_ParsedBenchmarkModel> models) {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Column(
        children: [
          for (final model in models) _buildSingleModelCard(model),
        ],
      ),
    );
  }

  Widget _buildSingleModelCard(_ParsedBenchmarkModel m) {
    final bool isShuffle = m.modelName.toLowerCase().contains('shuffle');
    final Color accentColor =
        isShuffle ? const Color(0xFF0D9488) : const Color(0xFF2563EB);
    final Color lightBg =
        isShuffle ? const Color(0xFFF0FDFA) : const Color(0xFFEFF6FF);
    final double totalMs = m.prepMean + m.inferMean;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Model
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    m.modelName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: lightBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  'FP16 • ${m.modelSize}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Latency Hero
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: lightBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'RATA-RATA INFERENSI',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      '± ${m.inferStd.toStringAsFixed(2)} ms',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      m.inferMean.toStringAsFixed(2),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Text(
                      'ms',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Median: ${m.inferMedian.toStringAsFixed(1)} ms',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 3, horizontal: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          'Min: ${m.inferMin.toStringAsFixed(1)} ms',
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569)),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 3, horizontal: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          'Max: ${m.inferMax.toStringAsFixed(1)} ms',
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569)),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Detail List
          _buildRowItem(
            icon: Icons.auto_fix_high_rounded,
            iconColor: const Color(0xFFD97706),
            label: 'Pre-proses (CLAHE 8x8)',
            value: '${m.prepMean.toStringAsFixed(1)} ms',
          ),
          const Divider(height: 10, color: Color(0xFFF1F5F9)),
          _buildRowItem(
            icon: Icons.timer_outlined,
            iconColor: const Color(0xFF2563EB),
            label: 'Total Waktu per Sel',
            value: '${totalMs.toStringAsFixed(1)} ms',
          ),
          const Divider(height: 10, color: Color(0xFFF1F5F9)),
          _buildRowItem(
            icon: Icons.memory_rounded,
            iconColor: const Color(0xFF9333EA),
            label: 'Penggunaan RAM (PSS)',
            value: '${m.ramPss.toStringAsFixed(1)} MB',
          ),
          const Divider(height: 10, color: Color(0xFFF1F5F9)),
          _buildRowItem(
            icon: Icons.repeat_rounded,
            iconColor: const Color(0xFF64748B),
            label: 'Siklus Pengujian',
            value: '${m.totalRuns} run (${m.warmupRuns} warm-up)',
          ),
        ],
      ),
    );
  }

  Widget _buildRowItem({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF475569),
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildTextTab() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.all(10),
      child: Scrollbar(
        thumbVisibility: true,
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SelectableText(
            widget.reportText,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 11.0,
              color: Color(0xFF1E293B),
              height: 1.45,
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// LAYAR 3: HALAMAN HASIL PREDIKSI LENGKAP (Sesuai Screen 3. Hasil Prediksi Stitch)
// =============================================================================
class ResultDetailScreen extends StatefulWidget {
  final ClassificationResult primaryResult;
  final ClassificationResult? comparisonResult;
  final AppMode initialMode;
  final String? benchmarkReport;
  final DualModelBenchmarkReport? dualBenchmarkReport;
  final ModelBenchmarkReport? singleBenchmarkReport;

  const ResultDetailScreen({
    super.key,
    required this.primaryResult,
    this.comparisonResult,
    this.initialMode = AppMode.user,
    this.benchmarkReport,
    this.dualBenchmarkReport,
    this.singleBenchmarkReport,
  });

  @override
  State<ResultDetailScreen> createState() => _ResultDetailScreenState();
}

class _ResultDetailScreenState extends State<ResultDetailScreen> {
  late AppMode _currentMode;
  bool _showDetailedVisualizations = false;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.initialMode;
    if (_currentMode == AppMode.penelitian &&
        widget.benchmarkReport != null &&
        widget.benchmarkReport!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showBenchmarkDialog(context, widget.benchmarkReport!);
        }
      });
    }
  }

  void _showBenchmarkDialog(
    BuildContext context,
    String reportText, {
    String? titleText,
  }) {
    final String title = titleText ??
        (widget.comparisonResult != null
            ? 'Hasil Komparasi Skripsi\nDual Model'
            : 'Hasil Benchmark (10 Sesi)\n${widget.primaryResult.architecture.displayName}');
    String csvData = reportText;
    String jsonData = reportText;
    if (widget.dualBenchmarkReport != null) {
      csvData = widget.dualBenchmarkReport!.toCsv();
      jsonData = widget.dualBenchmarkReport!.toJsonString();
    } else if (widget.singleBenchmarkReport != null) {
      final r = widget.singleBenchmarkReport!;
      csvData =
          '# BENCHMARK ${r.model.displayName.toUpperCase()} (10 SESI x 10 RUN)\n'
          '# Tanggal: ${r.timestamp.toIso8601String()}\n'
          '# Perangkat: ${r.deviceModel} (${r.cpuCores} Cores)\n'
          '${DualModelBenchmarkReport.csvHeader}\n${r.sessions.map((s) => s.toCsvRow()).join('\n')}';
      jsonData = const JsonEncoder.withIndent('  ')
          .convert(widget.singleBenchmarkReport!.toMap());
    }

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return BenchmarkDetailDialog(
          reportText: reportText,
          titleText: title,
          csvData: csvData,
          jsonData: jsonData,
          singleReport: widget.singleBenchmarkReport,
          dualReport: widget.dualBenchmarkReport,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.primaryResult;
    final secondary = widget.comparisonResult;
    final bool hasDual = secondary != null;

    return Scaffold(
      backgroundColor: StitchColors.surface,
      appBar: AppBar(
        backgroundColor: StitchColors.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          _currentMode == AppMode.user ? 'Detail Skrining' : 'Detail Riset',
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: StitchColors.onSurface,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: InkWell(
              onTap: () {
                setState(() {
                  _currentMode = _currentMode == AppMode.user
                      ? AppMode.penelitian
                      : AppMode.user;
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _currentMode == AppMode.user
                      ? const Color(0xFFEEF4FE)
                      : const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _currentMode == AppMode.user
                        ? const Color(0xFF1B58BF)
                        : const Color(0xFF0D9488),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _currentMode == AppMode.user
                          ? Icons.person_rounded
                          : Icons.science_rounded,
                      size: 14,
                      color: _currentMode == AppMode.user
                          ? const Color(0xFF1B58BF)
                          : const Color(0xFF0F766E),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _currentMode == AppMode.user ? 'USER' : 'PENELITIAN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _currentMode == AppMode.user
                            ? const Color(0xFF1B58BF)
                            : const Color(0xFF0F766E),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bar Pemilih Mode Interaktif (Beralih instan antara Mode User dan Mode Penelitian)
            _buildModeSwitchBar(),
            const SizedBox(height: 12),

            // Bar Konteks Teknis Singkat
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: StitchColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '224 × 224 RGB',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: StitchColors.onSurfaceVariant,
                    ),
                  ),
                ),
                if (hasDual)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: const Text(
                      'Komparasi 2 Model',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0369A1),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // GAMBAR MIKROSKOPIS YANG DIUNGGAH
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.file(
                  primary.imageFile,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 1. Badge Model Terpilih (Sesuai Stitch Screen 11966a3bd5fd4c42aba7e572de16447c)
            Center(
              child: buildModelTerpilihBadge(
                primary,
                comparisonResult: secondary,
              ),
            ),
            const SizedBox(height: 10),

            // 2. Card Diagnosa Prediksi
            buildDiagnosaPrediksiCard(primary, mode: _currentMode),
            if (_currentMode == AppMode.penelitian) ...[
              const SizedBox(height: 12),
              buildPerformaKomputasiMobileCard(
                primary,
                comparisonResult: secondary,
              ),
              if (widget.benchmarkReport != null &&
                  widget.benchmarkReport!.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showBenchmarkDialog(
                      context,
                      widget.benchmarkReport!,
                    ),
                    icon: const Icon(Icons.analytics_outlined, size: 16),
                    label: const Text(
                      'Lihat / Salin Log Benchmark On-Device (100x)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1B5EC9),
                      backgroundColor: const Color(0xFFEEF4FE),
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ] else ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: Color(0xFF64748B),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hasil skrining awal berbasis citra mikroskopis darah tepi. Bukan pengganti diagnosis laboratorium.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // 4. Primary Button: Lihat Detail Hasil & Visualisasi
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _showDetailedVisualizations = !_showDetailedVisualizations;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B5EC9),
                  foregroundColor: Colors.white,
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        _showDetailedVisualizations
                            ? 'Sembunyikan Detail Visualisasi'
                            : 'Lihat Detail Hasil & Visualisasi',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      _showDetailedVisualizations
                          ? Icons.keyboard_arrow_up
                          : Icons.chevron_right,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // 5. Secondary Button: Tutup
            SizedBox(
              width: double.infinity,
              height: 42,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF475569),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

            // 6. Visualisasi Detail (Ditampilkan saat tombol ditekan)
            if (_showDetailedVisualizations) ...[
              const SizedBox(height: 20),
              const Divider(color: Color(0xFFE2E8F0), thickness: 1),
              const SizedBox(height: 12),
              if (_currentMode == AppMode.user) ...[
                _buildUserModeResultCard(primary: primary),
              ] else ...[
                if (hasDual) ...[
                  _buildDualModelComparisonCard(
                    primary: primary,
                    secondary: secondary,
                  ),
                  const SizedBox(height: 14),
                ],
                _buildResearchModeResultCard(
                  titlePrefix: hasDual ? 'Model 1 (Utama)' : 'Model Aktif',
                  result: primary,
                ),
                if (secondary != null) ...[
                  const SizedBox(height: 14),
                  _buildResearchModeResultCard(
                    titlePrefix: 'Model 2 (Pembanding)',
                    result: secondary,
                  ),
                ],
                const SizedBox(height: 16),
                _buildCytomorphologyDescriptorCard(primary),
              ],
              const SizedBox(height: 14),
              // Catatan Akademik / Medis di bagian bawah visualisasi
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: StitchColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 18,
                      color: StitchColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _currentMode == AppMode.user
                            ? 'Catatan Medis: Aplikasi ini ditujukan untuk skrining awal apusan mikroskopis darah tepi dan bukan diagnosis definitif. Konsultasikan selalu dengan dokter spesialis patologi klinik.'
                            : 'Catatan Akademik: Inferensi dieksekusi secara lokal on-device menggunakan TensorFlow Lite Float16. Hasil klasifikasi merupakan alat bantu analisis mikroskopis.',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: StitchColors.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Segmented switch bar di layar detail untuk beralih mode secara langsung
  Widget _buildModeSwitchBar() {
    final bool isUser = _currentMode == AppMode.user;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _currentMode = AppMode.user),
              borderRadius: BorderRadius.circular(9),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isUser
                      ? StitchColors.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: isUser
                      ? [
                          BoxShadow(
                            color: StitchColors.primaryContainer
                                .withValues(alpha: 0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.account_circle_outlined,
                      size: 15,
                      color:
                          isUser ? Colors.white : StitchColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Mode User',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isUser
                              ? Colors.white
                              : StitchColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _currentMode = AppMode.penelitian),
              borderRadius: BorderRadius.circular(9),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: !isUser ? const Color(0xFF0D9488) : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: !isUser
                      ? [
                          BoxShadow(
                            color:
                                const Color(0xFF0D9488).withValues(alpha: 0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.biotech_outlined,
                      size: 15,
                      color: !isUser
                          ? Colors.white
                          : StitchColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Mode Penelitian',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: !isUser
                              ? Colors.white
                              : StitchColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // KARTU MODE USER (Sederhana, HEM -> NORMAL, Tanpa Persentase, Disclaimer)
  // ===========================================================================
  Widget _buildUserModeResultCard({required ClassificationResult primary}) {
    final Color badgeBgColor;
    final Color badgeTextColor;
    final Color cardBorderColor;
    final Color cardBgColor;

    if (primary.isUndetermined) {
      badgeBgColor = const Color(0xFFE2E8F0);
      badgeTextColor = const Color(0xFF334155);
      cardBorderColor = const Color(0xFFCBD5E1);
      cardBgColor = const Color(0xFFF8FAFC);
    } else if (primary.isUncertain) {
      badgeBgColor = const Color(0xFFFEF3C7);
      badgeTextColor = const Color(0xFF92400E);
      cardBorderColor = const Color(0xFFFDE68A);
      cardBgColor = const Color(0xFFFFFBEB);
    } else {
      badgeBgColor = primary.isLeukemia
          ? StitchColors.errorContainer
          : StitchColors.secondaryFixed;
      badgeTextColor = primary.isLeukemia
          ? StitchColors.onErrorContainer
          : StitchColors.onSecondaryFixed;
      cardBorderColor = primary.isLeukemia
          ? const Color(0xFFFECACA)
          : const Color(0xFFBBF7D0);
      cardBgColor = primary.isLeukemia
          ? const Color(0xFFFEF2F2)
          : const Color(0xFFF0FDF4);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorderColor, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    primary.isUndetermined
                        ? Icons.help_outline_rounded
                        : (primary.isUncertain
                            ? Icons.warning_amber_rounded
                            : (primary.isLeukemia
                                ? Icons.warning_rounded
                                : Icons.check_circle_rounded)),
                    size: 20,
                    color: primary.isUndetermined
                        ? const Color(0xFF64748B)
                        : (primary.isUncertain
                            ? const Color(0xFFD97706)
                            : (primary.isLeukemia
                                ? StitchColors.error
                                : StitchColors.secondary)),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'HASIL KLASIFIKASI',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: StitchColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  primary.statusText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Teks Utama: ALL, NORMAL, Kemungkinan ALL, Kemungkinan NORMAL, atau Tidak dapat menentukan hasil
          Text(
            primary.getUserModeHeadline(),
            style: TextStyle(
              fontSize: primary.isUndetermined ? 22 : 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: primary.isUndetermined
                  ? const Color(0xFF334155)
                  : (primary.isLeukemia
                      ? StitchColors.error
                      : StitchColors.secondary),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            primary.isLeukemia
                ? 'Akut Limfoblastik Leukemia (ALL)'
                : 'Spesimen Sel Darah Normal (HEM)',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: StitchColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),

          // Kotak Pesan Arahan Klinis Sesuai Kategori
          if (primary.isUncertain) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.medical_services_outlined,
                    size: 18,
                    color: Color(0xFFB45309),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Kemungkinan ${primary.userFacingLabel}, untuk kepastian silakan konsultasi ke dokter ahli.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92400E),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (primary.isUndetermined) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    size: 18,
                    color: Color(0xFF64748B),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Aplikasi tidak dapat menentukan hasil klasifikasi karena tingkat keyakinan komputasional berada di bawah ambang batas (70%). Disarankan evaluasi apusan darah tepi lanjutan.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: primary.isLeukemia
                      ? const Color(0xFFFECACA)
                      : const Color(0xFFBBF7D0),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    primary.isLeukemia
                        ? Icons.verified_user_outlined
                        : Icons.check_circle_outline,
                    size: 18,
                    color: primary.isLeukemia
                        ? StitchColors.error
                        : StitchColors.secondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hasil skrining awal mengindikasikan sel darah ${primary.userFacingLabel}. Konfirmasikan dengan evaluasi dokter ahli patologi klinik.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: primary.isLeukemia
                            ? StitchColors.onErrorContainer
                            : StitchColors.onSecondaryFixed,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================================================
  // KARTU MODE PENELITIAN (Detail Teknis, Confidence %, P(ALL), P(HEM), Latensi)
  // ===========================================================================
  Widget _buildResearchModeResultCard({
    required String titlePrefix,
    required ClassificationResult result,
  }) {
    final Color badgeBgColor;
    final Color badgeTextColor;

    if (result.isUndetermined) {
      badgeBgColor = const Color(0xFFE2E8F0);
      badgeTextColor = const Color(0xFF334155);
    } else if (result.isUncertain) {
      badgeBgColor = const Color(0xFFFEF3C7);
      badgeTextColor = const Color(0xFF92400E);
    } else {
      badgeBgColor = result.isLeukemia
          ? StitchColors.errorContainer
          : StitchColors.secondaryFixed;
      badgeTextColor = result.isLeukemia
          ? StitchColors.onErrorContainer
          : StitchColors.onSecondaryFixed;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Arsitektur Model Responsif dengan Badge On-Device yang Aman dari Overflow
          LayoutBuilder(
            builder: (context, constraints) {
              // Badge [ ✓ On-Device ] berdesain pill yang proporsional
              final Widget onDeviceBadge = Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: StitchColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: StitchColors.secondary.withValues(alpha: 0.20),
                    width: 0.8,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 13,
                      color: StitchColors.secondary,
                    ),
                    SizedBox(width: 4.5),
                    Text(
                      'On-Device',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: StitchColors.secondary,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              );

              // Jika lebar kartu sempit (< 320px), susun info model dan badge vertikal agar tidak berdesakan
              if (constraints.maxWidth < 320) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.memory_rounded,
                          size: 18,
                          color: StitchColors.secondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$titlePrefix: ${result.architecture.displayName}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: StitchColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'TFLite • ${result.architecture.quantization} • ${result.architecture.estimatedSizeMb} MB',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: StitchColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    onDeviceBadge,
                  ],
                );
              }

              // Untuk layar dengan ruang kartu cukup (>= 320px), susun horizontal dengan Expanded yang aman
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.memory_rounded,
                          size: 18,
                          color: StitchColors.secondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$titlePrefix: ${result.architecture.displayName}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: StitchColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'TFLite • ${result.architecture.quantization} • ${result.architecture.estimatedSizeMb} MB',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: StitchColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  onDeviceBadge,
                ],
              );
            },
          ),
          const Divider(height: 22, color: StitchColors.surfaceContainer),

          // Baris Prediksi Kelas & Nilai Confidence
          LayoutBuilder(
            builder: (context, predConstraints) {
              final isTight = predConstraints.maxWidth < 260;
              final classColumn = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PREDIKSI KELAS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: StitchColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    result.displayPrediction,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: result.isUndetermined
                          ? const Color(0xFF334155)
                          : (result.isLeukemia
                              ? StitchColors.error
                              : StitchColors.secondary),
                    ),
                  ),
                ],
              );

              final confidenceColumn = Column(
                crossAxisAlignment:
                    isTight ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeBgColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      result.statusText,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: badgeTextColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Confidence: ${(result.confidence * 100).toStringAsFixed(2)}%',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: StitchColors.onSurface,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              );

              if (isTight) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    classColumn,
                    const SizedBox(height: 8),
                    confidenceColumn,
                  ],
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: classColumn),
                  const SizedBox(width: 8),
                  confidenceColumn,
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // Bar Distribusi Probabilitas Tensor Output P(ALL) dan P(HEM)
          _buildProbabilityBar(
            label: 'P(ALL) - Akut Limfoblastik Leukemia',
            probability: result.allProbability,
            color: StitchColors.error,
          ),
          _buildProbabilityBar(
            label: 'P(HEM) - Hematopoietik Normal',
            probability: result.hemProbability,
            color: StitchColors.secondary,
          ),
          const SizedBox(height: 12),

          // Baris Metrik On-Device (Latensi Inferensi & Preprocessing)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: StitchColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 5,
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      size: 15,
                      color: StitchColors.secondary,
                    ),
                    Text.rich(
                      TextSpan(
                        text: 'Waktu Inferensi: ',
                        style: const TextStyle(
                          fontSize: 12,
                          color: StitchColors.onSurfaceVariant,
                        ),
                        children: [
                          TextSpan(
                            text: '${result.inferenceTimeMs} ms',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: StitchColors.onSurface,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Text(
                  'Pre-proc: ${result.preprocessingTimeMs} ms',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: StitchColors.onSurfaceVariant,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Indikator batang visual untuk probabilitas kelas tensor
  Widget _buildProbabilityBar({
    required String label,
    required double probability,
    required Color color,
  }) {
    final String pctString = (probability * 100).toStringAsFixed(2);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: StitchColors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$pctString%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: probability.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: StitchColors.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  /// Kartu perbandingan dan evaluasi konsensus dua model (MobileNetV3-Large vs ShuffleNetV2)
  Widget _buildDualModelComparisonCard({
    required ClassificationResult primary,
    required ClassificationResult secondary,
  }) {
    final ClassificationResult mobilenet =
        primary.architecture == ModelArchitecture.mobileNetV3Large
            ? primary
            : secondary;
    final ClassificationResult shufflenet =
        primary.architecture == ModelArchitecture.shuffleNetV2
            ? primary
            : secondary;

    final ModelComparisonVerdict verdict =
        ModelComparisonVerdict.combineModelResults(
      mobileNetResult: mobilenet,
      shuffleNetResult: shufflenet,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: verdict.isConsensus
              ? StitchColors.secondaryContainer
              : const Color(0xFFFDE68A),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: verdict.isConsensus
                      ? StitchColors.secondaryFixed
                      : const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  verdict.isConsensus ? Icons.verified : Icons.compare_arrows,
                  color: verdict.isConsensus
                      ? StitchColors.secondary
                      : const Color(0xFFD97706),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'EVALUASI DUA MODEL',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: StitchColors.secondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: verdict.isConsensus
                                ? StitchColors.secondaryFixed
                                : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            verdict.isConsensus
                                ? 'Konsensus: Selaras'
                                : 'Konsensus: Berbeda',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: verdict.isConsensus
                                  ? StitchColors.onSecondaryFixed
                                  : const Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${primary.architecture.shortName}: ${primary.isUncertain ? "Kemungkinan ${primary.isLeukemia ? "ALL" : "NORMAL"}" : primary.label.toUpperCase()} (${(primary.confidence * 100).toStringAsFixed(1)}%) vs ${secondary.architecture.shortName}: ${secondary.isUncertain ? "Kemungkinan ${secondary.isLeukemia ? "ALL" : "NORMAL"}" : secondary.label.toUpperCase()} (${(secondary.confidence * 100).toStringAsFixed(1)}%)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: StitchColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: StitchColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              verdict.academicNote,
              style: const TextStyle(
                fontSize: 11.5,
                color: StitchColors.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Kartu deskriptor sitomorfologi & pre-processing
  Widget _buildCytomorphologyDescriptorCard(ClassificationResult primary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.analytics_outlined,
                size: 16,
                color: StitchColors.secondary,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Deskriptor Sitomorfologi & Pre-processing',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: StitchColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: StitchColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: StitchColors.surfaceContainerHigh,
                width: 0.8,
              ),
            ),
            child: const Text(
              'Alur Pre-processing: Input Citra → Resize 224×224 → Scaling (/255.0) → Normalisasi RGB → Inferensi TFLite Float16 → Hasil Klasifikasi',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: StitchColors.onSurfaceVariant,
                height: 1.3,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: StitchColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Rasio Inti/Sitoplasma',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: StitchColors.onSurface,
                        ),
                      ),
                      Text(
                        primary.isLeukemia
                            ? 'Meningkat signifikan'
                            : 'Proporsional normal',
                        style: const TextStyle(
                          fontSize: 11,
                          color: StitchColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: StitchColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Waktu Pre-processing',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: StitchColors.onSurface,
                        ),
                      ),
                      Text(
                        '${primary.preprocessingTimeMs} ms (Resize + CLAHE + Normalisasi)',
                        style: const TextStyle(
                          fontSize: 11,
                          color: StitchColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
