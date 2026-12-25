package it.mttbrbr.orma

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/** Widget "questa settimana": km, corse e un pulsante per partire. */
class WeekWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
    }

    companion object {
        private const val PREFS = "orma_week_widget"

        /** Testi già pronti (lingua e formato) da Dart. */
        fun save(context: Context, data: Map<String, Any?>) {
            val e = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            for (k in listOf("label", "value", "unit", "sub", "action", "zero", "zeroSub")) {
                e.putString(k, data[k] as? String ?: "")
            }
            e.putLong("weekEnd", (data["weekEnd"] as? Number)?.toLong() ?: 0L)
            e.apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, WeekWidget::class.java))
            if (ids.isNotEmpty()) render(context, manager, ids)
        }

        private fun render(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val p = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            // Settimana finita senza aprire l'app: si riparte da zero.
            val stale = System.currentTimeMillis() >= p.getLong("weekEnd", Long.MAX_VALUE)
            val value = if (stale) p.getString("zero", "0") else p.getString("value", "–")
            val sub = if (stale) p.getString("zeroSub", "") else p.getString("sub", "")

            val open = PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java)
                    .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val start = PendingIntent.getActivity(
                context, 1,
                Intent(context, MainActivity::class.java)
                    .setAction(MainActivity.ACTION_START_RUN)
                    .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            for (id in ids) {
                val v = RemoteViews(context.packageName, R.layout.orma_week_widget)
                v.setTextViewText(R.id.widget_label, p.getString("label", "ORMA"))
                v.setTextViewText(R.id.widget_value, value)
                v.setTextViewText(R.id.widget_unit, p.getString("unit", "km"))
                v.setTextViewText(R.id.widget_sub, sub)
                v.setTextViewText(R.id.widget_start, p.getString("action", "▶"))
                v.setOnClickPendingIntent(android.R.id.background, open)
                v.setOnClickPendingIntent(R.id.widget_start, start)
                manager.updateAppWidget(id, v)
            }
        }
    }
}
