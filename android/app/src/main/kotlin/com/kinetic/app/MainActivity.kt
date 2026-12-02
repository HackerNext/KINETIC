package com.kinetic.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var kineticChannel: KineticMethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        kineticChannel = KineticMethodChannel(
            context = applicationContext,
            activity = this,
            messenger = flutterEngine.dartExecutor.binaryMessenger
        )
        kineticChannel?.register()
    }

    override fun onDestroy() {
        kineticChannel?.unregister()
        super.onDestroy()
    }
}
