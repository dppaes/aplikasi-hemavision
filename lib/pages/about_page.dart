import 'package:flutter/material.dart';

/// Halaman "Tentang Aplikasi" untuk tugas akhir klasifikasi citra sel darah
/// mikroskopis (ALL vs HEM / Normal) oleh Daffa Wiryawan (220411010079).
///
/// Memuat identitas aplikasi, logo mikroskopis, deskripsi sistem, profil peneliti,
/// dan tombol navigasi kembali sesuai referensi desain tugas akhir.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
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
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back,
                color: Colors.white,
              ),
              tooltip: 'Kembali',
              onPressed: () => Navigator.of(context).pop(),
            ),
            titleSpacing: 0,
            title: const Text(
              'Tentang Aplikasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                      ],
                    ),

                    const SizedBox(height: 28),

                    // TOMBOL KEMBALI FULL WIDTH
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF174EB6),
                          foregroundColor: Colors.white,
                          elevation: 1,
                          shadowColor:
                              const Color(0xFF174EB6).withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Kembali',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
