package pt.portulingo.portulingo

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // In-app updates for copies that did not come from Play.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "portulingo/update").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "installer" -> result.success(installer())
                    "install" -> result.success(install(File(call.argument<String>("path")!!)))
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("update", e.message, null)
            }
        }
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

    @Suppress("DEPRECATION")
    private fun installer(): String? =
        if (Build.VERSION.SDK_INT >= 30) packageManager.getInstallSourceInfo(packageName).installingPackageName
        else packageManager.getInstallerPackageName(packageName)

    // False: the user has to allow installs from this app first.
    private fun install(apk: File): Boolean {
        if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
            startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
            return false
        }
        val uri = FileProvider.getUriForFile(this, "$packageName.updates", apk)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        return true
    }
}

// Its own class, so it cannot clash with a plugin's FileProvider.
class UpdateProvider : FileProvider()
