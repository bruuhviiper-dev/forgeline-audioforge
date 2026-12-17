package com.forgelinelabs.audioforge

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AudioProcessorChannel(applicationContext).setup(flutterEngine.dartExecutor.binaryMessenger)
    }
}
