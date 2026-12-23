package ru.nhtk.nhtk_schedule

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import ru.nhtk.nhtk_schedule.widget.WidgetRefreshWorker
import java.io.File

/**
 * Точка входа приложения + нативные мосты Flutter ↔ Android:
 *  - «ru.nhtk.schedule/widget»  — снапшот и обновление системных виджетов;
 *  - «ru.nhtk.schedule/updater» — текущая версия пакета и установка скачанного APK обновления.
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

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "ru.nhtk.schedule/updater"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getAppVersion" -> {
                    try {
                        val info = currentPackageInfo()
                        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            info.longVersionCode
                        } else {
                            @Suppress("DEPRECATION")
                            info.versionCode.toLong()
                        }
                        result.success(
                            mapOf(
                                "versionName" to (info.versionName ?: ""),
                                "versionCode" to versionCode.toInt()
                            )
                        )
                    } catch (e: Exception) {
                        result.error("APP_VERSION_ERROR", e.message, null)
                    }
                }
                "canInstallPackages" -> {
                    val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        packageManager.canRequestPackageInstalls()
                    } else {
                        true
                    }
                    result.success(allowed)
                }
                "openInstallPermissionSettings" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    } catch (_: Exception) {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_SECURITY_SETTINGS).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                            )
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SETTINGS_OPEN_ERROR", e.message, null)
                        }
                    }
                }
                "installApk" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("INVALID_PATH", "Путь к APK не указан", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val file = File(path).canonicalFile
                        if (file.parentFile != File(cacheDir, "updates").canonicalFile ||
                            !file.name.endsWith(".apk", ignoreCase = true) ||
                            !file.isFile || file.length() <= 0L) {
                            result.error("FILE_NOT_FOUND", "Файл APK не найден", null)
                            return@setMethodCallHandler
                        }
                        val validationError = validateUpdate(file)
                        if (validationError != null) {
                            result.error("INCOMPATIBLE_APK", validationError, null)
                            return@setMethodCallHandler
                        }
                        val uri = FileProvider.getUriForFile(
                            this,
                            "$packageName.fileprovider",
                            file
                        )
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("INSTALL_APK_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Fail with an actionable message before opening Android's generic installer. */
    @Suppress("DEPRECATION")
    private fun validateUpdate(file: File): String? {
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            PackageManager.GET_SIGNATURES
        }
        val incoming = packageManager.getPackageArchiveInfo(file.absolutePath, flags)
            ?: return "Android не может прочитать APK. Удалите загрузку и скачайте пакет заново."
        if (incoming.packageName != packageName) {
            return "Этот APK предназначен для другого приложения. Скачайте релиз Расписания НХТК."
        }
        val installed = packageManager.getPackageInfo(packageName, flags)
        val newCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) incoming.longVersionCode
            else incoming.versionCode.toLong()
        val oldCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) installed.longVersionCode
            else installed.versionCode.toLong()
        if (newCode <= oldCode) {
            return "Сборка APK не новее установленной. Нужен релиз с большим номером сборки (versionCode)."
        }
        val compatible = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = incoming.signingInfo
            val signers = info?.apkContentsSigners
            if (info == null || signers.isNullOrEmpty()) false
            else if (info.hasMultipleSigners()) {
                signers.map { it.toCharsString() }.toSet() ==
                    installed.signingInfo?.apkContentsSigners?.map { it.toCharsString() }?.toSet()
            } else {
                // Accept the installed certificate in the incoming signing lineage,
                // including a valid Android signing-key rotation.
                val oldSigners = installed.signingInfo?.apkContentsSigners
                val history = info.signingCertificateHistory ?: signers
                !oldSigners.isNullOrEmpty() && oldSigners.all { old -> history.any { it == old } }
            }
        } else {
            val old = installed.signatures
            val next = incoming.signatures
            !old.isNullOrEmpty() && !next.isNullOrEmpty() &&
                old.map { it.toCharsString() }.toSet() == next.map { it.toCharsString() }.toSet()
        }
        if (!compatible) {
            return "APK подписан другим ключом. Обновить приложение без потери данных можно только сборкой с совместимой подписью. Сообщите разработчику; не удаляйте приложение, если хотите сохранить данные."
        }
        return null
    }

    private fun currentPackageInfo(): PackageInfo {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageInfo(
                packageName,
                PackageManager.PackageInfoFlags.of(0)
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(packageName, 0)
        }
    }
}
