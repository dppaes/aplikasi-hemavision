import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_all_dan_hem/models/benchmark_models.dart';
import 'package:app_all_dan_hem/models/classification_result.dart';
import 'package:app_all_dan_hem/services/performance_service.dart';

void main() {
  group('Pengujian Metodologi Benchmark & Statistik Skripsi', () {
    test('Verifikasi Perhitungan Rata-rata & Simpangan Baku Sampel (N - 1)', () {
      // Sampel data pengujian latency inferensi
      final List<double> samples = [10.0, 20.0, 30.0];

      final double mean = PerformanceService.calculateSampleMean(samples);
      expect(mean, equals(20.0));

      // Rumus sampel standar deviasi: s = sqrt(sum((x - mean)^2) / (n - 1))
      // (10 - 20)^2 = 100, (20 - 20)^2 = 0, (30 - 20)^2 = 100 -> Total = 200 / (3 - 1) = 100 -> sqrt = 10.0
      final double sampleStd = PerformanceService.calculateSampleStd(samples, mean);
      expect(sampleStd, equals(10.0));

      // Edge case: n = 1 -> std dev harus 0.0
      expect(PerformanceService.calculateSampleStd([42.0]), equals(0.0));
      // Edge case: list kosong -> 0.0
      expect(PerformanceService.calculateSampleMean([]), equals(0.0));
      expect(PerformanceService.calculateSampleStd([]), equals(0.0));
    });

    test('Verifikasi Perhitungan Persentase Penggunaan CPU Aktual', () {
      const int cpuCores = 8; // Realme 7 Helio G95 memiliki 8 core
      final startSnap = PerformanceSnapshot(
        cpuTimeMs: 1000,
        totalPssMb: 80.0,
        nativePssMb: 40.0,
        dalvikPssMb: 20.0,
        totalRssMb: 95.0,
        cpuCores: cpuCores,
        deviceModel: 'Realme 7',
        osVersion: 'Android 11',
        isNativeAndroid: true,
        timestamp: DateTime.now(),
      );

      // Setelah 5000 ms wall-clock time, proses mengonsumsi 2000 ms CPU time (ΔT_cpu = 1000 ms)
      final endSnap = PerformanceSnapshot(
        cpuTimeMs: 2000,
        totalPssMb: 82.5,
        nativePssMb: 41.0,
        dalvikPssMb: 20.5,
        totalRssMb: 97.0,
        cpuCores: cpuCores,
        deviceModel: 'Realme 7',
        osVersion: 'Android 11',
        isNativeAndroid: true,
        timestamp: DateTime.now(),
      );

      final cpuResult = PerformanceService.calculateCpuUsage(
        startSnapshot: startSnap,
        endSnapshot: endSnap,
        wallClockElapsedMs: 5000,
      );

      expect(cpuResult.isValid, isTrue);
      expect(cpuResult.cpuTimeDeltaMs, equals(1000));
      expect(cpuResult.wallTimeMs, equals(5000));
      // 1-Core Equivalent: (1000 / 5000) * 100 = 20.0%
      expect(cpuResult.cpuPercentCoreEq, closeTo(20.0, 0.01));
      // Total Multi-Core SoC (8 Cores): 20.0 / 8 = 2.5%
      expect(cpuResult.cpuPercentTotal, closeTo(2.5, 0.01));
    });

    test('Verifikasi Agregasi 10 Sesi Benchmark dan Ekspor CSV & JSON', () {
      final List<BenchmarkSessionResult> sessions = [];

      for (int i = 1; i <= 10; i++) {
        sessions.add(
          BenchmarkSessionResult(
            model: ModelArchitecture.mobileNetV3Large,
            sessionIndex: i,
            warmupRuns: 10,
            inferenceRuns: 50,
            preprocessingLatencyMs: 65.0 + (i * 0.5),
            inferenceLatenciesMs: List.generate(50, (k) => 120.0 + (k * 0.2)),
            inferenceMeanMs: 125.0 + (i * 0.2),
            inferenceStdMs: 4.5,
            inferenceMinMs: 118.0,
            inferenceMaxMs: 135.0,
            inferenceMedianMs: 124.8,
            cpuPercentTotal: 12.0 + (i * 0.1),
            cpuPercentCoreEq: 96.0 + (i * 0.8),
            ramPssMb: 78.0 + (i * 0.2),
            ramRssMb: 92.0 + (i * 0.3),
            deviceModel: 'Realme 7 (Helio G95)',
            cpuCores: 8,
            timestamp: DateTime(2026, 11, 26, 20, i),
          ),
        );
      }

      final report = ModelBenchmarkReport.fromSessions(
        model: ModelArchitecture.mobileNetV3Large,
        sessions: sessions,
      );

      expect(report.sessions.length, equals(10));
      expect(report.inferMeanMs, greaterThan(125.0));
      expect(report.prepMeanMs, greaterThan(65.0));
      expect(report.ramPssMeanMb, greaterThan(78.0));
      expect(report.cpuTotalMean, greaterThan(12.0));

      // Verifikasi format ringkasan teks tidak null dan memuat metrik penting
      final String text = report.toFormattedSummaryText();
      expect(text.contains('BENCHMARK MobileNetV3-Large'), isTrue);
      expect(text.contains('10 Sesi'), isTrue);
      expect(text.contains('RAM (PSS)'), isTrue);

      // Buat mockup untuk ShuffleNetV2 agar bisa menguji DualModelBenchmarkReport
      final List<BenchmarkSessionResult> shuffleSessions = sessions.map((s) {
        return BenchmarkSessionResult(
          model: ModelArchitecture.shuffleNetV2,
          sessionIndex: s.sessionIndex,
          warmupRuns: 10,
          inferenceRuns: 50,
          preprocessingLatencyMs: s.preprocessingLatencyMs,
          inferenceLatenciesMs: s.inferenceLatenciesMs,
          inferenceMeanMs: s.inferenceMeanMs * 0.85,
          inferenceStdMs: 3.8,
          inferenceMinMs: 95.0,
          inferenceMaxMs: 115.0,
          inferenceMedianMs: 105.0,
          cpuPercentTotal: 9.5,
          cpuPercentCoreEq: 76.0,
          ramPssMb: 54.0,
          ramRssMb: 68.0,
          deviceModel: s.deviceModel,
          cpuCores: s.cpuCores,
          timestamp: s.timestamp,
        );
      }).toList();

      final shuffleReport = ModelBenchmarkReport.fromSessions(
        model: ModelArchitecture.shuffleNetV2,
        sessions: shuffleSessions,
      );

      final dualReport = DualModelBenchmarkReport(
        mobileNetReport: report,
        shuffleNetReport: shuffleReport,
        timestamp: DateTime(2026, 11, 26, 21, 0),
      );

      // Verifikasi output CSV memuat header standar dan 20 baris data (10 sesi x 2 model)
      final String csv = dualReport.toCsv();
      expect(csv.contains(DualModelBenchmarkReport.csvHeader), isTrue);
      expect(csv.contains('MobileNetV3-Large'), isTrue);
      expect(csv.contains('ShuffleNetV2'), isTrue);

      // Verifikasi output JSON terstruktur dan valid (dapat di-decode kembali)
      final String jsonStr = dualReport.toJsonString();
      final Map<String, dynamic> decoded = jsonDecode(jsonStr);
      expect(decoded.containsKey('mobilenetv3_large'), isTrue);
      expect(decoded.containsKey('shufflenetv2'), isTrue);
      expect(decoded['mobilenetv3_large']['sessions'].length, equals(10));
      expect(decoded['shufflenetv2']['sessions'].length, equals(10));
    });
  });
}
