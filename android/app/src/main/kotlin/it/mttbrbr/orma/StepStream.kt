package it.mttbrbr.orma

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel

/**
 * Manda a Dart l'istante (ms) di ogni passo rilevato dal telefono.
 *
 * Attivo solo mentre si registra una corsa. A schermo spento i passi
 * continuano ad arrivare grazie al foreground service e al wakelock del GPS.
 * Senza sensore o senza permesso non arriva niente.
 */
class StepStream(context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private val sensors = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var sink: EventChannel.EventSink? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val detector = sensors.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR) ?: return
        sink = events
        sensors.registerListener(this, detector, SensorManager.SENSOR_DELAY_NORMAL)
    }

    override fun onCancel(arguments: Any?) {
        sensors.unregisterListener(this)
        sink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        sink?.success(event.timestamp / 1_000_000)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    companion object {
        const val CHANNEL = "it.mttbrbr.orma/steps"
    }
}
