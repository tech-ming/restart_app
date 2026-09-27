package gabrimatic.info.restart

import android.content.Context
import android.content.Intent
import android.os.Process
import androidx.annotation.NonNull
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/**
 * 应用重启插件（Android）：通过 `restart` 通道杀掉当前进程并冷启动应用。
 *
 * 只重建 Activity 不够彻底：宿主若缓存了 FlutterEngine（如 audio_service），
 * 新 Activity 会复用旧引擎，Dart 状态原样保留。
 */
class RestartPlugin : FlutterPlugin, MethodCallHandler {
    private lateinit var context: Context
    private lateinit var channel: MethodChannel

    override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        context = flutterPluginBinding.applicationContext
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "restart")
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: Result) {
        if (call.method == "restartApp") {
            // 先回包：进程随后会被杀，之后再回包 Dart 侧收不到
            result.success("ok")
            restartApp()
        } else {
            result.notImplemented()
        }
    }

    override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    /** 拉起独立进程的 [RestartActivity]，由它杀掉本进程并重新启动应用 */
    private fun restartApp() {
        val intent = Intent(context, RestartActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            putExtra(RestartActivity.EXTRA_MAIN_PID, Process.myPid())
        }
        context.startActivity(intent)
    }
}
