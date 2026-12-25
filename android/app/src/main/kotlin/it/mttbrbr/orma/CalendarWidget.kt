package it.mttbrbr.orma

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.os.Bundle
import android.widget.RemoteViews
import java.util.Calendar
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

/**
 * Widget "calendario": un pallino per giorno (colonne = settimane, righe =
 * lunedì…domenica), pieno nei giorni di corsa. Le settimane mostrate
 * dipendono dalla larghezza del widget; la più recente è a destra.
 */
class CalendarWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) {
        render(context, manager, id)
    }

    companion object {
        private const val PREFS = "orma_calendar_widget"

        /** Da Dart: coppie [giorno dal 1/1/1970 (data locale), km]. */
        fun save(context: Context, data: Map<String, Any?>) {
            val pairs = (data["days"] as? List<*>)?.mapNotNull { e ->
                val l = e as? List<*> ?: return@mapNotNull null
                val d = (l.getOrNull(0) as? Number)?.toLong() ?: return@mapNotNull null
                val km = (l.getOrNull(1) as? Number)?.toDouble() ?: 0.0
                "$d:$km"
            } ?: return
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("days2", pairs.joinToString(","))
                .apply()
            val manager = AppWidgetManager.getInstance(context)
            for (id in manager.getAppWidgetIds(ComponentName(context, CalendarWidget::class.java))) {
                render(context, manager, id)
            }
        }

        private fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("days2", "") ?: ""
            val days = raw.split(",").mapNotNull {
                val parts = it.split(":")
                val d = parts.getOrNull(0)?.toLongOrNull() ?: return@mapNotNull null
                d to (parts.getOrNull(1)?.toDoubleOrNull() ?: 0.0)
            }.toMap()

            // Dimensioni in dp (in verticale: larghezza minima, altezza massima).
            val o = manager.getAppWidgetOptions(id)
            val wDp = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH).takeIf { it > 0 } ?: 110
            val hDp = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT).takeIf { it > 0 } ?: 50
            val density = context.resources.displayMetrics.density
            // Piccolo (1 riga di celle): niente titolo, margini stretti, solo pallini.
            val compact = hDp < 90
            val padH = if (compact) 12f else 14f
            val padV = if (compact) 7f else 14f
            val titleH = if (compact) 0f else 22f
            val gridW = max(40f, wDp - 2 * padH) * density
            val gridH = max(28f, hDp - 2 * padV - titleH) * density

            val now = Calendar.getInstance()
            val today = epochDay(now.get(Calendar.YEAR), now.get(Calendar.MONTH) + 1, now.get(Calendar.DAY_OF_MONTH))
            val (bitmap, shown) = draw(days, today, gridW.toInt(), gridH.toInt())

            val v = RemoteViews(context.packageName, R.layout.orma_calendar_widget)
            v.setImageViewBitmap(R.id.calendar_grid, bitmap)
            v.setViewVisibility(R.id.calendar_title, if (compact) android.view.View.GONE else android.view.View.VISIBLE)
            val px = { dp: Float -> (dp * density).toInt() }
            v.setViewPadding(android.R.id.background, px(padH), px(padV), px(padH), px(padV))
            v.setTextViewText(
                R.id.calendar_title,
                context.resources.getQuantityString(R.plurals.calendar_run_days, shown, shown),
            )
            val open = PendingIntent.getActivity(
                context, 2,
                Intent(context, MainActivity::class.java)
                    .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            v.setOnClickPendingIntent(android.R.id.background, open)
            manager.updateAppWidget(id, v)
        }

        /** Grigi per livello: dalla corsa più corta (scuro) alla più lunga (bianco). */
        private val levels = intArrayOf(
            Color.rgb(0x5C, 0x5C, 0x5C),
            Color.rgb(0x8E, 0x8E, 0x8E),
            Color.rgb(0xC2, 0xC2, 0xC2),
            Color.WHITE,
        )

        /**
         * Soglie dei livelli: i quartili dei km dei giorni di corsa, così
         * l'intensità è relativa alle proprie abitudini.
         */
        fun thresholds(km: Collection<Double>): DoubleArray {
            if (km.isEmpty()) return doubleArrayOf(0.0, 0.0, 0.0)
            val s = km.sorted()
            fun q(p: Double) = s[min(s.size - 1, (p * s.size).toInt())]
            return doubleArrayOf(q(0.25), q(0.5), q(0.75))
        }

        fun level(km: Double, t: DoubleArray): Int = when {
            km > t[2] -> 3
            km > t[1] -> 2
            km > t[0] -> 1
            else -> 0
        }

        /** Disegna la griglia; restituisce anche i giorni di corsa mostrati. */
        fun draw(days: Map<Long, Double>, today: Long, w: Int, h: Int): Pair<Bitmap, Int> {
            val cell = h / 7f
            val weeks = min(53, max(4, floor(w / cell).toInt()))
            val bmp = Bitmap.createBitmap(max(1, (weeks * cell).toInt()), max(1, h), Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            val r = cell * 0.36f
            val empty = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.rgb(0x2E, 0x2E, 0x2E) }
            val full = Paint(Paint.ANTI_ALIAS_FLAG)
            val t = thresholds(days.values)
            // Tutti i giorni uguali (o uno solo): pieno bianco.
            val flat = t[0] == t[2]
            val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                style = Paint.Style.STROKE
                strokeWidth = max(1.5f, cell * 0.08f)
            }
            // 1/1/1970 era giovedì: lunedì = 0.
            val thisMonday = today - Math.floorMod(today + 3, 7L)
            val first = thisMonday - (weeks - 1) * 7L
            var shown = 0
            for (col in 0 until weeks) {
                for (row in 0 until 7) {
                    val d = first + col * 7L + row
                    if (d > today) continue
                    val cx = col * cell + cell / 2
                    val cy = row * cell + cell / 2
                    when {
                        d in days -> {
                            full.color = if (flat) Color.WHITE else levels[level(days.getValue(d), t)]
                            c.drawCircle(cx, cy, r, full)
                            if (d == today) c.drawCircle(cx, cy, r - ring.strokeWidth / 2, ring)
                            shown++
                        }
                        d == today -> c.drawCircle(cx, cy, r - ring.strokeWidth / 2, ring)
                        else -> c.drawCircle(cx, cy, r, empty)
                    }
                }
            }
            return bmp to shown
        }

        /** Giorni dal 1/1/1970 (calendario gregoriano, H. Hinnant). */
        fun epochDay(y0: Int, m: Int, d: Int): Long {
            val y = (if (m <= 2) y0 - 1 else y0).toLong()
            val era = Math.floorDiv(y, 400L)
            val yoe = y - era * 400
            val mp = (m + 9) % 12
            val doy = (153 * mp + 2) / 5 + d - 1
            val doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
            return era * 146097 + doe - 719468
        }
    }
}
