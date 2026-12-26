package pt.portulingo.portulingo

import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The speech engine reads real files, so the bundled model is streamed out of the APK once.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "portulingo/model").setMethodCallHandler { call, result ->
            if (call.method != "copy") return@setMethodCallHandler result.notImplemented()
            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(call.argument<String>("asset")!!)
            val target = File(call.argument<String>("path")!!)
            val bytes = call.argument<Number>("bytes")!!.toLong()
            thread {
                try {
                    if (target.length() != bytes) {
                        val part = File(target.path + ".part")
                        assets.open(key).use { input -> part.outputStream().use { input.copyTo(it) } }
                        check(part.renameTo(target))
                    }
                    runOnUiThread { result.success(null) }
                } catch (e: Exception) {
                    runOnUiThread { result.error("copy", e.message, null) }
                }
            }
        }
    }
}
