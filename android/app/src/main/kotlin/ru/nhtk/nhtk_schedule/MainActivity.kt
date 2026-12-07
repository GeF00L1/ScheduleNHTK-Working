package ru.nhtk.nhtk_schedule

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import ru.nhtk.nhtk_schedule.widget.WidgetRefreshWorker
import java.io.File

/**
 * Точка входа приложения + мост Flutter ↔ виджеты.
 * Канал «ru.nhtk.schedule/widget»:
 *   updateSnapshot { json } — сохранить снапшот и обновить виджеты немедленно;
 *   refresh — перерисовать виджеты из сохранённого снапшота.
 */
class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "ru.nhtk.schedule/widget"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateSnapshot" -> {
                    val json = call.argument<String>("json")
                    try {
                        val file = File(filesDir, "widget_snapshot.json")
                        file.writeText(json ?: "{}")
                        WidgetRefreshWorker.ensureScheduled(applicationContext)
                        WidgetRefreshWorker.refreshNow(applicationContext)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("WIDGET_SNAPSHOT_ERROR", e.message, null)
                    }
                }
                "refresh" -> {
                    WidgetRefreshWorker.ensureScheduled(applicationContext)
                    WidgetRefreshWorker.refreshNow(applicationContext)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
