package app.arta.finance

import android.content.Intent
import android.graphics.Rect
import android.os.Build
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Of its own, so that it never clashes with the FileProvider of a plugin. */
class UpdateProvider : FileProvider()

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val updates = File(filesDir, "updates").apply { mkdirs() }
        // What was fetched before this version was installed is of no use now.
        val installed = packageManager.getPackageInfo(packageName, 0).lastUpdateTime
        updates.listFiles()?.filter { it.lastModified() < installed }?.forEach { it.delete() }

        // lib/features/profile/data/update_installer.dart
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.arta.finance/update")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "directory" -> {
                        updates.mkdirs()
                        result.success(updates.path)
                    }
                    "install" -> try {
                        val apk = File(call.arguments as String)
                        check(apk.exists()) { "the APK is gone" }
                        val uri = FileProvider.getUriForFile(this, "$packageName.update", apk)
                        startActivity(
                            Intent(Intent.ACTION_VIEW)
                                .setDataAndType(uri, "application/vnd.android.package-archive")
                                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
                        )
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("install", e.message, null)
                    }
                    else -> result.notImplemented()
                }
            }

        // lib/app/amounts_tab.dart: a pull there moves the tab, and is not "back".
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.arta.finance/edge")
            .setMethodCallHandler { call, result ->
                if (call.method != "exclude") return@setMethodCallHandler result.notImplemented()
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val side = call.arguments as List<*>
                    window.decorView.systemGestureExclusionRects =
                        if (side.size < 4) {
                            emptyList()
                        } else {
                            val (left, top, right, bottom) = side.map { it as Int }
                            listOf(Rect(left, top, right, bottom))
                        }
                }
                result.success(null)
            }
    }
}
