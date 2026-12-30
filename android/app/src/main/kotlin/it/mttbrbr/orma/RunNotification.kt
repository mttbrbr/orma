package it.mttbrbr.orma

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.util.TypedValue
import android.widget.RemoteViews

/**
 * Ritmo, distanza e tempo nella notifica della corsa, leggibili anche dal
 * blocco schermo. Usa lo stesso id del servizio GPS (geolocator), così ne
 * sostituisce il testo fisso invece di aggiungere una seconda notifica.
 */
object RunNotification {
    /** GeolocatorLocationService.ONGOING_NOTIFICATION_ID. */
    private const val ID = 75415
    private const val CHANNEL = "orma_run"

    fun update(context: Context, data: Map<String, Any?>?) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (data == null) {
            manager.cancel(ID)
            return
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Importanza normale ma muta: quelle silenziose sul blocco
            // possono restare nascoste.
            val channel = NotificationChannel(
                CHANNEL,
                data["channel"] as String,
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                setSound(null, null)
                enableVibration(false)
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(channel)
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
            setPackage(null)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED
        }
        builder
            .setSmallIcon(R.drawable.ic_stat_orma)
            .setContentTitle(data["title"] as String)
            .setContentText("${data["pace"]} · ${data["distance"]} km · ${data["time"]}")
            .setSubText(data["title"] as String)
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(views(context, data, 28f))
            .setCustomBigContentView(views(context, data, 44f))
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setCategory(Notification.CATEGORY_WORKOUT)
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setShowWhen(false)
        if (open != null) {
            builder.setContentIntent(
                PendingIntent.getActivity(
                    context, 0, open,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        manager.notify(ID, builder.build())
    }

    private fun views(context: Context, data: Map<String, Any?>, size: Float) =
        RemoteViews(context.packageName, R.layout.orma_run_notification).apply {
            setTextViewText(R.id.run_pace_label, data["paceLabel"] as String)
            setTextViewText(R.id.run_pace, data["pace"] as String)
            setTextViewText(R.id.run_distance_label, data["distanceLabel"] as String)
            setTextViewText(R.id.run_distance, data["distance"] as String)
            setTextViewText(R.id.run_time_label, data["timeLabel"] as String)
            val moving = (data["movingMs"] as Number).toLong()
            setChronometer(
                R.id.run_time,
                SystemClock.elapsedRealtime() - moving,
                null,
                data["running"] == true,
            )
            for (id in intArrayOf(R.id.run_pace, R.id.run_distance, R.id.run_time)) {
                setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_DIP, size)
            }
        }
}
