package it.mttbrbr.orma

import android.app.Activity
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Durante la corsa tiene l'app visibile sopra il blocco schermo e dice a Dart
 * quando il telefono è bloccato. Il blocco resta: per uscire serve lo sblocco.
 */
class LockScreen(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, CHANNEL)
    private val keyguard = activity.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
    private var enabled = false
    private var sent: Boolean? = null

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            // A schermo spento si prepara già la vista bloccata: alla
            // riaccensione non si vedono (né si toccano) PAUSA e STOP.
            if (intent.action == Intent.ACTION_SCREEN_OFF) send(true) else refresh()
        }
    }

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "showWhenLocked" -> {
                    setEnabled(call.arguments == true)
                    result.success(null)
                }
                "notification" -> {
                    @Suppress("UNCHECKED_CAST")
                    RunNotification.update(activity.applicationContext, call.arguments as Map<String, Any?>?)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Rilegge lo stato del blocco. */
    fun refresh() = send(keyguard.isKeyguardLocked)

    fun dispose() {
        setEnabled(false)
        channel.setMethodCallHandler(null)
    }

    private fun setEnabled(value: Boolean) {
        // Prima di Android 8.1 la funzione non c'è: resta il blocco normale.
        if (value == enabled || Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) return
        enabled = value
        sent = null
        activity.setShowWhenLocked(value)
        if (value) {
            val filter = IntentFilter().apply {
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_SCREEN_ON)
                addAction(Intent.ACTION_USER_PRESENT)
            }
            activity.registerReceiver(receiver, filter)
            refresh()
        } else {
            activity.unregisterReceiver(receiver)
        }
    }

    private fun send(locked: Boolean) {
        if (!enabled || locked == sent) return
        sent = locked
        channel.invokeMethod("locked", locked)
    }

    companion object {
        const val CHANNEL = "it.mttbrbr.orma/lock"
    }
}
