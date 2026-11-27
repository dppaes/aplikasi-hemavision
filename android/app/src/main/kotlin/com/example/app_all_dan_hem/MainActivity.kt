package com.example.app_all_dan_hem

import android.os.Build
import android.os.Debug
import android.os.Process
import android.os.SystemClock
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.app_all_dan_hem/performance"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getPerformanceSnapshot" -> {
                    try {
                        val memInfo = Debug.MemoryInfo()
                        Debug.getMemoryInfo(memInfo)
                        val map = HashMap<String, Any>()
                        
                        val cpuTime = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                            Process.getElapsedCpuTime()
                        } else {
                            SystemClock.elapsedRealtime()
                        }
                        map["cpuTimeMs"] = cpuTime
                        map["totalPssKb"] = memInfo.totalPss
                        map["nativePssKb"] = memInfo.nativePss
                        map["dalvikPssKb"] = memInfo.dalvikPss
                        map["totalPrivateDirtyKb"] = memInfo.totalPrivateDirty
                        map["cpuCores"] = Runtime.getRuntime().availableProcessors()
                        map["deviceModel"] = "${Build.MANUFACTURER} ${Build.MODEL}"
                        map["androidVersion"] = Build.VERSION.RELEASE
                        result.success(map)
                    } catch (e: Exception) {
                        result.error("PERF_ERROR", e.message, null)
                    }
                }
                "getProcessCpuTimeMs" -> {
                    try {
                        val cpuTime = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                            Process.getElapsedCpuTime()
                        } else {
                            SystemClock.elapsedRealtime()
                        }
                        result.success(cpuTime)
                    } catch (e: Exception) {
                        result.error("CPU_ERROR", e.message, null)
                    }
                }
                "getMemoryInfo" -> {
                    try {
                        val memInfo = Debug.MemoryInfo()
                        Debug.getMemoryInfo(memInfo)
                        val map = HashMap<String, Any>()
                        map["totalPssKb"] = memInfo.totalPss
                        map["nativePssKb"] = memInfo.nativePss
                        map["dalvikPssKb"] = memInfo.dalvikPss
                        map["totalPrivateDirtyKb"] = memInfo.totalPrivateDirty
                        result.success(map)
                    } catch (e: Exception) {
                        result.error("MEM_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}

