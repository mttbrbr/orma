package it.mttbrbr.orma

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var lock: LockScreen? = null

    /** Azione arrivata con l'avvio (scorciatoia), letta una volta da Dart. */
    private var pendingAction: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, StepStream.CHANNEL)
            .setStreamHandler(StepStream(applicationContext))
        lock?.dispose()
        lock = LockScreen(this, flutterEngine.dartExecutor.binaryMessenger)
        pendingAction = actionOf(intent)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "takeAction" -> {
                        result.success(pendingAction)
                        pendingAction = null
                    }
                    "updateWidget" -> {
                        @Suppress("UNCHECKED_CAST")
                        val data = call.arguments as Map<String, Any?>
                        WeekWidget.save(this, data)
                        CalendarWidget.save(this, data)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        lock?.refresh()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        lock?.refresh()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        lock?.dispose()
        lock = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        actionOf(intent)?.let { channel?.invokeMethod("action", it) }
    }

    private fun actionOf(i: Intent?): String? {
        if (i == null) return null
        // Riaperta dalle app recenti: l'intent è quello vecchio, da ignorare.
        if (i.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        return if (i.action == ACTION_START_RUN) "start_run" else null
    }

    companion object {
        const val CHANNEL = "it.mttbrbr.orma/home"
        const val ACTION_START_RUN = "it.mttbrbr.orma.START_RUN"
    }
}
