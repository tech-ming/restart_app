package gabrimatic.info.restart

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.os.Process

/**
 * 重启中转页：运行在独立的 `:restart` 进程，杀掉主进程后重新拉起启动页，再结束自身进程。
 *
 * 由独立进程执行 kill，保证启动新页面时主进程已不存在，新页面必然跑在全新进程里。
 */
class RestartActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val mainPid = intent.getIntExtra(EXTRA_MAIN_PID, -1)
        if (mainPid > 0) {
            Process.killProcess(mainPid)
        }

        packageManager.getLaunchIntentForPackage(packageName)?.let { launchIntent ->
            launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
            startActivity(launchIntent)
        }

        finish()
        Runtime.getRuntime().exit(0)
    }

    companion object {
        /** 待结束的主进程 pid */
        const val EXTRA_MAIN_PID = "gabrimatic.info.restart.EXTRA_MAIN_PID"
    }
}
