import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Cuplikan performa sistem saat ini (CPU Time, PSS, RSS, dan identitas perangkat).
class PerformanceSnapshot {
  /// Waktu kumulatif CPU proses (user + system time) dalam milidetik
  /// diperoleh dari android.os.Process.getElapsedCpuTime().
  final int cpuTimeMs;

  /// Penggunaan RAM Proportional Set Size (PSS) proses dalam MegaByte (MB)
  /// diperoleh dari android.os.Debug.MemoryInfo.totalPss.
  final double totalPssMb;

  /// PSS memori Native (C++/TFLite runtime heap) dalam MB
  final double nativePssMb;

  /// PSS memori Dalvik/ART VM dalam MB
  final double dalvikPssMb;

  /// Penggunaan RAM Resident Set Size (RSS) proses dalam MB
  /// diperoleh dari android.os.Debug.MemoryInfo.totalRss atau ProcessInfo.currentRss.
  final double totalRssMb;

  /// Jumlah inti (core) prosesor yang tersedia di perangkat
  final int cpuCores;

  /// Model perangkat (contoh: "Realme RMX2151")
  final String deviceModel;

  /// Versi sistem operasi Android (contoh: "11")
  final String osVersion;

  /// Indikator apakah metrik diperoleh langsung dari native Android MethodChannel
  final bool isNativeAndroid;

  /// Timestamp saat snapshot performa diambil
  final DateTime timestamp;

  const PerformanceSnapshot({
    required this.cpuTimeMs,
    required this.totalPssMb,
    required this.nativePssMb,
    required this.dalvikPssMb,
    required this.totalRssMb,
    required this.cpuCores,
    required this.deviceModel,
    required this.osVersion,
    required this.isNativeAndroid,
    required this.timestamp,
  });

  @override
  String toString() {
    return 'PerformanceSnapshot(cpuTimeMs: $cpuTimeMs, PSS: ${totalPssMb.toStringAsFixed(2)} MB, '
        'RSS: ${totalRssMb.toStringAsFixed(2)} MB, Cores: $cpuCores, Device: $deviceModel)';
  }
}

/// Hasil evaluasi beban komputasi CPU selama interval pengujian.
class CpuUsageResult {
  /// Delta waktu CPU proses dalam milidetik (ΔT_cpu)
  final int cpuTimeDeltaMs;

  /// Durasi wall-clock aktual dalam milidetik (ΔT_wall)
  final int wallTimeMs;

  /// Jumlah inti prosesor (N_cores)
  final int cpuCores;

  /// Persentase CPU dinormalisasi ke seluruh inti SoC (0% - 100%):
  /// CPU% = (ΔT_cpu / (ΔT_wall * N_cores)) * 100%
  final double cpuPercentTotal;

  /// Persentase CPU ekuivalen satu inti penuh / Linux top (0% - N_cores * 100%):
  /// CPU%_core = (ΔT_cpu / ΔT_wall) * 100%
  final double cpuPercentCoreEq;

  /// Keterangan validitas metrik
  final bool isValid;

  const CpuUsageResult({
    required this.cpuTimeDeltaMs,
    required this.wallTimeMs,
    required this.cpuCores,
    required this.cpuPercentTotal,
    required this.cpuPercentCoreEq,
    required this.isValid,
  });

  @override
  String toString() {
    return 'CpuUsageResult(Total: ${cpuPercentTotal.toStringAsFixed(2)}%, '
        'CoreEq: ${cpuPercentCoreEq.toStringAsFixed(2)}%, Cores: $cpuCores)';
  }
}

/// Layanan penghubung native Android untuk mengukur metrik performa komputasi
/// (CPU time aktual via android.os.Process.getElapsedCpuTime() dan RAM PSS via Debug.MemoryInfo).
class PerformanceService {
  static const MethodChannel _channel =
      MethodChannel('com.example.app_all_dan_hem/performance');

  /// Mengambil snapshot performa terkini dari sistem Android (atau fallback jika di desktop/test).
  static Future<PerformanceSnapshot> getSnapshot() async {
    final DateTime now = DateTime.now();

    if (!kIsWeb && Platform.isAndroid) {
      try {
        final Map<dynamic, dynamic>? result =
            await _channel.invokeMethod<Map<dynamic, dynamic>>('getPerformanceSnapshot');

        if (result != null) {
          final int cpuTime = (result['cpuTimeMs'] as num?)?.toInt() ?? 0;
          final int totalPssKb = (result['totalPssKb'] as num?)?.toInt() ?? 0;
          final int nativePssKb = (result['nativePssKb'] as num?)?.toInt() ?? 0;
          final int dalvikPssKb = (result['dalvikPssKb'] as num?)?.toInt() ?? 0;
          final int totalRssKb = (result['totalRssKb'] as num?)?.toInt() ?? 0;
          final int cores = (result['cpuCores'] as num?)?.toInt() ?? Platform.numberOfProcessors;
          final String device = (result['deviceModel'] as String?) ?? 'Android Device';
          final String version = (result['androidVersion'] as String?) ?? 'Unknown';

          final double rssMbFallback = ProcessInfo.currentRss / (1024.0 * 1024.0);

          return PerformanceSnapshot(
            cpuTimeMs: cpuTime,
            totalPssMb: totalPssKb / 1024.0,
            nativePssMb: nativePssKb / 1024.0,
            dalvikPssMb: dalvikPssKb / 1024.0,
            totalRssMb: totalRssKb > 0 ? (totalRssKb / 1024.0) : rssMbFallback,
            cpuCores: math.max(1, cores),
            deviceModel: device,
            osVersion: 'Android $version',
            isNativeAndroid: true,
            timestamp: now,
          );
        }
      } catch (e) {
        debugPrint('[PerformanceService] Warning: Gagal memanggil native MethodChannel: $e');
      }
    }

    // Fallback untuk unit testing pada Windows/host runner
    final double rssMb = ProcessInfo.currentRss / (1024.0 * 1024.0);
    return PerformanceSnapshot(
      cpuTimeMs: 0,
      totalPssMb: rssMb,
      nativePssMb: rssMb * 0.4,
      dalvikPssMb: rssMb * 0.3,
      totalRssMb: rssMb,
      cpuCores: math.max(1, Platform.numberOfProcessors),
      deviceModel: Platform.operatingSystem,
      osVersion: Platform.operatingSystemVersion,
      isNativeAndroid: false,
      timestamp: now,
    );
  }

  /// Menghitung persentase beban CPU aktual berdasarkan selisih waktu CPU proses
  /// (Process.getElapsedCpuTime()) dibandingkan dengan wall-clock time durasi pengujian.
  static CpuUsageResult calculateCpuUsage({
    required PerformanceSnapshot startSnapshot,
    required PerformanceSnapshot endSnapshot,
    required int wallClockElapsedMs,
  }) {
    final int cpuCores = math.max(1, endSnapshot.cpuCores);
    final int deltaCpuMs = endSnapshot.cpuTimeMs - startSnapshot.cpuTimeMs;

    // Jika native channel tidak tersedia (misal unit test) atau durasi tidak valid
    if (!startSnapshot.isNativeAndroid || !endSnapshot.isNativeAndroid || deltaCpuMs < 0 || wallClockElapsedMs <= 0) {
      return CpuUsageResult(
        cpuTimeDeltaMs: math.max(0, deltaCpuMs),
        wallTimeMs: wallClockElapsedMs,
        cpuCores: cpuCores,
        cpuPercentTotal: 0.0,
        cpuPercentCoreEq: 0.0,
        isValid: false,
      );
    }

    // Single core equivalent: (ΔT_cpu / ΔT_wall) * 100%
    final double coreEqPercent = (deltaCpuMs / wallClockElapsedMs) * 100.0;

    // Total multi-core SoC normalized: (ΔT_cpu / (ΔT_wall * cpuCores)) * 100%
    final double totalSocPercent = coreEqPercent / cpuCores;

    return CpuUsageResult(
      cpuTimeDeltaMs: deltaCpuMs,
      wallTimeMs: wallClockElapsedMs,
      cpuCores: cpuCores,
      cpuPercentTotal: totalSocPercent.clamp(0.0, 100.0),
      cpuPercentCoreEq: coreEqPercent.clamp(0.0, 100.0 * cpuCores),
      isValid: true,
    );
  }

  /// Menghitung nilai rata-rata aritmetika sampel (sample mean).
  static double calculateSampleMean(List<num> values) {
    if (values.isEmpty) return 0.0;
    final double sum = values.fold<double>(0.0, (prev, element) => prev + element.toDouble());
    return sum / values.length;
  }

  /// Menghitung simpangan baku sampel (sample standard deviation, N - 1).
  static double calculateSampleStd(List<num> values, [double? precomputedMean]) {
    if (values.length <= 1) return 0.0;
    final double mean = precomputedMean ?? calculateSampleMean(values);
    final double sumSquaredDiff = values.fold<double>(
      0.0,
      (prev, element) => prev + math.pow(element.toDouble() - mean, 2),
    );
    final double variance = sumSquaredDiff / (values.length - 1);
    return math.sqrt(variance);
  }
}
