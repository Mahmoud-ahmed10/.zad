package com.mahmoudahmed.zad

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // مسار ملف APK للتطبيق المثبّت (لمشاركته مع الآخرين)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zad/app")
            .setMethodCallHandler { call, result ->
                if (call.method == "apkPath") {
                    result.success(applicationInfo.sourceDir)
                } else {
                    result.notImplemented()
                }
            }
    }
}
