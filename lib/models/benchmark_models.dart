import 'dart:convert';
import 'dart:math' as math;
import 'classification_result.dart';
import '../services/performance_service.dart';

/// Data hasil pengujian satu sesi benchmark (50 kali inferensi + 10 warm-up).
class BenchmarkSessionResult {
  final ModelArchitecture model;
  final int sessionIndex; // 1 .. 10
  final int warmupRuns; // 10
  final int inferenceRuns; // 50
  final double preprocessingLatencyMs;
  final List<double> inferenceLatenciesMs;
  final double inferenceMeanMs;
  final double inferenceStdMs;
  final double inferenceMinMs;
  final double inferenceMaxMs;
  final double inferenceMedianMs;
  final double cpuPercentTotal; // Normalisasi seluruh core (0 - 100%)
  final double cpuPercentCoreEq; // Ekuivalen 1 core (0 - N*100%)
  final double ramPssMb; // Proportional Set Size (Android Debug.MemoryInfo)
  final double ramRssMb; // Resident Set Size (ProcessInfo.currentRss)
  final String deviceModel;
  final int cpuCores;
  final DateTime timestamp;

  const BenchmarkSessionResult({
    required this.model,
    required this.sessionIndex,
    required this.warmupRuns,
    required this.inferenceRuns,
    required this.preprocessingLatencyMs,
    required this.inferenceLatenciesMs,
    required this.inferenceMeanMs,
    required this.inferenceStdMs,
    required this.inferenceMinMs,
    required this.inferenceMaxMs,
    required this.inferenceMedianMs,
    required this.cpuPercentTotal,
    required this.cpuPercentCoreEq,
    required this.ramPssMb,
    required this.ramRssMb,
    required this.deviceModel,
    required this.cpuCores,
    required this.timestamp,
  });

  /// Total latensi satu siklus klasifikasi (Pre-processing + Rata-rata Inferensi)
  double get totalLatencyMs => preprocessingLatencyMs + inferenceMeanMs;

  Map<String, dynamic> toMap() {
    return {
      'model_id': model.id,
      'model_name': model.displayName,
      'session_index': sessionIndex,
      'timestamp': timestamp.toIso8601String(),
      'device_model': deviceModel,
      'cpu_cores': cpuCores,
      'warmup_runs': warmupRuns,
      'inference_runs': inferenceRuns,
      'preprocessing_ms': preprocessingLatencyMs,
      'inference_mean_ms': inferenceMeanMs,
      'inference_std_ms': inferenceStdMs,
      'inference_min_ms': inferenceMinMs,
      'inference_max_ms': inferenceMaxMs,
      'inference_median_ms': inferenceMedianMs,
      'total_latency_ms': totalLatencyMs,
      'cpu_percent_total_soc': cpuPercentTotal,
      'cpu_percent_single_core_eq': cpuPercentCoreEq,
      'ram_pss_mb': ramPssMb,
      'ram_rss_mb': ramRssMb,
      'raw_latencies_ms': inferenceLatenciesMs,
    };
  }

  String toCsvRow() {
    return '$sessionIndex,${model.displayName},$warmupRuns,$inferenceRuns,'
        '${preprocessingLatencyMs.toStringAsFixed(2)},'
        '${inferenceMeanMs.toStringAsFixed(2)},'
        '${inferenceStdMs.toStringAsFixed(2)},'
        '${inferenceMinMs.toStringAsFixed(2)},'
        '${inferenceMaxMs.toStringAsFixed(2)},'
        '${inferenceMedianMs.toStringAsFixed(2)},'
        '${totalLatencyMs.toStringAsFixed(2)},'
        '${cpuPercentTotal.toStringAsFixed(2)},'
        '${cpuPercentCoreEq.toStringAsFixed(2)},'
        '${ramPssMb.toStringAsFixed(2)},'
        '${ramRssMb.toStringAsFixed(2)},'
        '"$deviceModel ($cpuCores cores)",'
        '${timestamp.toIso8601String()}';
  }
}

/// Ringkasan agregat dari 10 sesi pengujian untuk satu model.
class ModelBenchmarkReport {
  final ModelArchitecture model;
  final List<BenchmarkSessionResult> sessions;
  final DateTime timestamp;
  final String deviceModel;
  final int cpuCores;

  // Nilai agregat (Rata-rata & Simpangan Baku Sampel)
  final double prepMeanMs;
  final double prepStdMs;
  final double inferMeanMs;
  final double inferStdMs;
  final double totalMeanMs;
  final double totalStdMs;
  final double cpuTotalMean;
  final double cpuTotalStd;
  final double cpuCoreEqMean;
  final double cpuCoreEqStd;
  final double ramPssMeanMb;
  final double ramPssStdMb;
  final double ramRssMeanMb;
  final double ramRssStdMb;

  ModelBenchmarkReport._({
    required this.model,
    required this.sessions,
    required this.timestamp,
    required this.deviceModel,
    required this.cpuCores,
    required this.prepMeanMs,
    required this.prepStdMs,
    required this.inferMeanMs,
    required this.inferStdMs,
    required this.totalMeanMs,
    required this.totalStdMs,
    required this.cpuTotalMean,
    required this.cpuTotalStd,
    required this.cpuCoreEqMean,
    required this.cpuCoreEqStd,
    required this.ramPssMeanMb,
    required this.ramPssStdMb,
    required this.ramRssMeanMb,
    required this.ramRssStdMb,
  });

  /// Membuat laporan agregat dari kumpulan 10 sesi hasil benchmark
  factory ModelBenchmarkReport.fromSessions({
    required ModelArchitecture model,
    required List<BenchmarkSessionResult> sessions,
  }) {
    if (sessions.isEmpty) {
      throw ArgumentError('Daftar sesi benchmark tidak boleh kosong.');
    }

    final prepList = sessions.map((s) => s.preprocessingLatencyMs).toList();
    final inferList = sessions.map((s) => s.inferenceMeanMs).toList();
    final totalList = sessions.map((s) => s.totalLatencyMs).toList();
    final cpuTotalList = sessions.map((s) => s.cpuPercentTotal).toList();
    final cpuCoreEqList = sessions.map((s) => s.cpuPercentCoreEq).toList();
    final pssList = sessions.map((s) => s.ramPssMb).toList();
    final rssList = sessions.map((s) => s.ramRssMb).toList();

    final double prepMean = PerformanceService.calculateSampleMean(prepList);
    final double prepStd = PerformanceService.calculateSampleStd(prepList, prepMean);

    final double inferMean = PerformanceService.calculateSampleMean(inferList);
    final double inferStd = PerformanceService.calculateSampleStd(inferList, inferMean);

    final double totalMean = PerformanceService.calculateSampleMean(totalList);
    final double totalStd = PerformanceService.calculateSampleStd(totalList, totalMean);

    final double cpuTotMean = PerformanceService.calculateSampleMean(cpuTotalList);
    final double cpuTotStd = PerformanceService.calculateSampleStd(cpuTotalList, cpuTotMean);

    final double cpuCoreMean = PerformanceService.calculateSampleMean(cpuCoreEqList);
    final double cpuCoreStd = PerformanceService.calculateSampleStd(cpuCoreEqList, cpuCoreMean);

    final double pssMean = PerformanceService.calculateSampleMean(pssList);
    final double pssStd = PerformanceService.calculateSampleStd(pssList, pssMean);

    final double rssMean = PerformanceService.calculateSampleMean(rssList);
    final double rssStd = PerformanceService.calculateSampleStd(rssList, rssMean);

    return ModelBenchmarkReport._(
      model: model,
      sessions: sessions,
      timestamp: DateTime.now(),
      deviceModel: sessions.first.deviceModel,
      cpuCores: sessions.first.cpuCores,
      prepMeanMs: prepMean,
      prepStdMs: prepStd,
      inferMeanMs: inferMean,
      inferStdMs: inferStd,
      totalMeanMs: totalMean,
      totalStdMs: totalStd,
      cpuTotalMean: cpuTotMean,
      cpuTotalStd: cpuTotStd,
      cpuCoreEqMean: cpuCoreMean,
      cpuCoreEqStd: cpuCoreStd,
      ramPssMeanMb: pssMean,
      ramPssStdMb: pssStd,
      ramRssMeanMb: rssMean,
      ramRssStdMb: rssStd,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'model_id': model.id,
      'model_name': model.displayName,
      'device_model': deviceModel,
      'cpu_cores': cpuCores,
      'session_count': sessions.length,
      'timestamp': timestamp.toIso8601String(),
      'aggregate_metrics': {
        'preprocessing_mean_ms': prepMeanMs,
        'preprocessing_std_ms': prepStdMs,
        'inference_mean_ms': inferMeanMs,
        'inference_std_ms': inferStdMs,
        'total_latency_mean_ms': totalMeanMs,
        'total_latency_std_ms': totalStdMs,
        'cpu_percent_total_soc_mean': cpuTotalMean,
        'cpu_percent_total_soc_std': cpuTotalStd,
        'cpu_percent_single_core_eq_mean': cpuCoreEqMean,
        'cpu_percent_single_core_eq_std': cpuCoreEqStd,
        'ram_pss_mean_mb': ramPssMeanMb,
        'ram_pss_std_mb': ramPssStdMb,
        'ram_rss_mean_mb': ramRssMeanMb,
        'ram_rss_std_mb': ramRssStdMb,
      },
      'sessions': sessions.map((s) => s.toMap()).toList(),
    };
  }

  String toFormattedSummaryText() {
    final int infRuns = sessions.isNotEmpty
        ? sessions.first.inferenceRuns * sessions.length
        : 100;
    final int warmup = sessions.isNotEmpty ? sessions.first.warmupRuns : 10;
    final double minVal = sessions.map((s) => s.inferenceMinMs).reduce(math.min);
    final double maxVal = sessions.map((s) => s.inferenceMaxMs).reduce(math.max);
    final double medVal = sessions.map((s) => s.inferenceMedianMs).reduce((a, b) => a + b) / sessions.length;
    final String divider = '=' * (16 + model.displayName.length);

    return '''
===== BENCHMARK ${model.displayName} =====
Warm-up (abaikan) : $warmup kali
Jumlah inferensi  : $infRuns kali (${sessions.length} Sesi)
Rata-rata infer   : ${inferMeanMs.toStringAsFixed(2)} ms
Minimum           : ${minVal.toStringAsFixed(2)} ms
Maksimum          : ${maxVal.toStringAsFixed(2)} ms
Median (P50)      : ${medVal.toStringAsFixed(2)} ms
Standar deviasi   : ${inferStdMs.toStringAsFixed(2)} ms
Pre-processing    : ${prepMeanMs.toStringAsFixed(2)} ms (${sessions.length} kali)
RAM (PSS)         : ${ramPssMeanMb.toStringAsFixed(2)} MB
$divider''';
  }
}

/// Laporan lengkap perbandingan kedua model (MobileNetV3-Large vs ShuffleNetV2)
/// untuk kebutuhan olah data skripsi.
class DualModelBenchmarkReport {
  final ModelBenchmarkReport mobileNetReport;
  final ModelBenchmarkReport shuffleNetReport;
  final DateTime timestamp;

  const DualModelBenchmarkReport({
    required this.mobileNetReport,
    required this.shuffleNetReport,
    required this.timestamp,
  });

  /// Header kolom CSV standar untuk ekspor data skripsi
  static const String csvHeader =
      'Session,Model,Warmup_Runs,Inference_Runs,Preprocessing_Ms,Inference_Mean_Ms,'
      'Inference_Std_Ms,Inference_Min_Ms,Inference_Max_Ms,Inference_Median_Ms,Total_Latency_Ms,'
      'CPU_Total_Percent,CPU_1Core_Eq_Percent,RAM_PSS_Mb,RAM_RSS_Mb,Device,Timestamp';

  /// Menghasilkan format CSV lengkap dari seluruh sesi kedua model
  String toCsv() {
    final StringBuffer sb = StringBuffer();
    sb.writeln('# PERBANDINGAN KINERJA MOBILENETV3-LARGE VS SHUFFLENETV2');
    sb.writeln('# Tanggal Pengujian: ${timestamp.toIso8601String()}');
    sb.writeln('# Perangkat: ${mobileNetReport.deviceModel} (${mobileNetReport.cpuCores} Cores)');
    sb.writeln(csvHeader);

    for (final s in mobileNetReport.sessions) {
      sb.writeln(s.toCsvRow());
    }
    for (final s in shuffleNetReport.sessions) {
      sb.writeln(s.toCsvRow());
    }

    return sb.toString();
  }

  /// Menghasilkan format JSON terstruktur lengkap
  String toJsonString() {
    final Map<String, dynamic> data = {
      'research_title':
          'Perbandingan Kinerja MobileNetV3-Large dan ShuffleNetV2 untuk Klasifikasi Citra Mikroskopis Sel Darah Normal dan Acute Lymphoblastic Leukemia (ALL) pada Perangkat Mobile',
      'generated_at': timestamp.toIso8601String(),
      'device_info': {
        'model': mobileNetReport.deviceModel,
        'cpu_cores': mobileNetReport.cpuCores,
      },
      'mobilenetv3_large': mobileNetReport.toMap(),
      'shufflenetv2': shuffleNetReport.toMap(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Teks perbandingan ringkas dua model yang sama persis dengan format gambar benchmark
  String toComparisonTableText() {
    final m = mobileNetReport;
    final s = shuffleNetReport;
    final int mInfRuns = m.sessions.isNotEmpty
        ? m.sessions.first.inferenceRuns * m.sessions.length
        : 100;
    final int sInfRuns = s.sessions.isNotEmpty
        ? s.sessions.first.inferenceRuns * s.sessions.length
        : 100;
    final int mWarmup = m.sessions.isNotEmpty ? m.sessions.first.warmupRuns : 10;
    final int sWarmup = s.sessions.isNotEmpty ? s.sessions.first.warmupRuns : 10;
    final double mMin = m.sessions.map((x) => x.inferenceMinMs).reduce(math.min);
    final double mMax = m.sessions.map((x) => x.inferenceMaxMs).reduce(math.max);
    final double mMed = m.sessions.map((x) => x.inferenceMedianMs).reduce((a, b) => a + b) / m.sessions.length;
    final double sMin = s.sessions.map((x) => x.inferenceMinMs).reduce(math.min);
    final double sMax = s.sessions.map((x) => x.inferenceMaxMs).reduce(math.max);
    final double sMed = s.sessions.map((x) => x.inferenceMedianMs).reduce((a, b) => a + b) / s.sessions.length;

    return '''
===== BENCHMARK MobileNetV3-Large =====
Warm-up (abaikan) : $mWarmup kali
Jumlah inferensi  : $mInfRuns kali (${m.sessions.length} Sesi)
Rata-rata infer   : ${m.inferMeanMs.toStringAsFixed(2)} ms
Minimum           : ${mMin.toStringAsFixed(2)} ms
Maksimum          : ${mMax.toStringAsFixed(2)} ms
Median (P50)      : ${mMed.toStringAsFixed(2)} ms
Standar deviasi   : ${m.inferStdMs.toStringAsFixed(2)} ms
Pre-processing    : ${m.prepMeanMs.toStringAsFixed(2)} ms (${m.sessions.length} kali)
RAM (PSS)         : ${m.ramPssMeanMb.toStringAsFixed(2)} MB
=======================================

===== BENCHMARK ShuffleNetV2 =====
Warm-up (abaikan) : $sWarmup kali
Jumlah inferensi  : $sInfRuns kali (${s.sessions.length} Sesi)
Rata-rata infer   : ${s.inferMeanMs.toStringAsFixed(2)} ms
Minimum           : ${sMin.toStringAsFixed(2)} ms
Maksimum          : ${sMax.toStringAsFixed(2)} ms
Median (P50)      : ${sMed.toStringAsFixed(2)} ms
Standar deviasi   : ${s.inferStdMs.toStringAsFixed(2)} ms
Pre-processing    : ${s.prepMeanMs.toStringAsFixed(2)} ms (${s.sessions.length} kali)
RAM (PSS)         : ${s.ramPssMeanMb.toStringAsFixed(2)} MB
==================================''';
  }
}
