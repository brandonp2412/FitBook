package com.presley.fit_book

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.net.Uri
import android.util.Log
import android.widget.Toast
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.documentfile.provider.DocumentFile
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedInputStream
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

private const val BACKUP_LOG_TAG = "BackupWorker"
private const val BACKUP_CHANNEL_ID = "backup_channel"
private const val BACKUP_METHOD_CHANNEL = "com.presley.fit_book/backup"

class BackupReceiver : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
                if (context == null) return
                val work = OneTimeWorkRequestBuilder<BackupWorker>().build()
                WorkManager.getInstance(context).enqueueUniqueWork(
                        "fitbook-automatic-backup",
                        ExistingWorkPolicy.KEEP,
                        work
                )
        }
}

/**
 * Runs scheduled backups in a headless Flutter engine. The live database is only
 * ever opened by the app's bundled SQLite: a second SQLite library in the same
 * process drops the other library's file locks and can corrupt the database.
 */
class BackupWorker(context: Context, parameters: WorkerParameters) : Worker(context, parameters) {
        override fun doWork(): Result {
                Log.d(BACKUP_LOG_TAG, "Performing automatic backup")
                val main = Handler(Looper.getMainLooper())
                val finished = CountDownLatch(1)
                var outcome = "retry"
                var engine: FlutterEngine? = null

                main.post {
                        try {
                                val loader = FlutterInjector.instance().flutterLoader()
                                loader.startInitialization(applicationContext)
                                loader.ensureInitializationCompleteAsync(
                                        applicationContext,
                                        null,
                                        main
                                ) {
                                        val started = FlutterEngine(applicationContext)
                                        engine = started
                                        MethodChannel(
                                                started.dartExecutor.binaryMessenger,
                                                BACKUP_METHOD_CHANNEL
                                        ).setMethodCallHandler { call, result ->
                                                when (call.method) {
                                                        "save" -> {
                                                                if (isStopped) {
                                                                        Log.d(BACKUP_LOG_TAG, "Backup stopped before saving")
                                                                        result.success("skipped")
                                                                        return@setMethodCallHandler
                                                                }
                                                                val uri = call.argument<String>("uri")
                                                                val path = call.argument<String>("path")
                                                                Thread {
                                                                        val status = saveArchive(uri, path)
                                                                        main.post { result.success(status) }
                                                                }.start()
                                                        }
                                                        "finish" -> {
                                                                outcome = call.arguments as? String ?: "retry"
                                                                result.success(null)
                                                                finished.countDown()
                                                        }
                                                        else -> result.notImplemented()
                                                }
                                        }
                                        started.dartExecutor.executeDartEntrypoint(
                                                DartExecutor.DartEntrypoint(
                                                        loader.findAppBundlePath(),
                                                        "automaticBackupMain"
                                                )
                                        )
                                }
                        } catch (e: Exception) {
                                Log.e(BACKUP_LOG_TAG, "Could not start backup engine", e)
                                finished.countDown()
                        }
                }

                val completed = finished.await(5, TimeUnit.MINUTES)
                main.post { engine?.destroy() }
                if (!completed) outcome = "retry"
                Log.d(BACKUP_LOG_TAG, "Backup outcome=$outcome")

                return when (outcome) {
                        "done", "skipped" -> Result.success()
                        "path_not_set" -> {
                                showError(applicationContext, R.string.backup_failed_path_not_set)
                                Result.failure()
                        }
                        "no_access" -> {
                                showError(applicationContext, R.string.backup_failed_directory_access)
                                Result.failure()
                        }
                        else -> {
                                showError(applicationContext, R.string.backup_failed_retry)
                                Result.failure()
                        }
                }
        }

        private fun showError(context: Context, message: Int) {
                Handler(Looper.getMainLooper()).post {
                        Toast.makeText(context, context.getString(message), Toast.LENGTH_LONG).show()
                }
        }

        private fun saveArchive(uri: String?, path: String?): String {
                if (uri == null || path == null) return "retry"
                val dir = try {
                        DocumentFile.fromTreeUri(applicationContext, Uri.parse(uri))
                } catch (e: Exception) {
                        null
                }
                if (dir == null || !dir.canWrite()) return "no_access"

                var incompleteFile: DocumentFile? = null
                try {
                        val date = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
                        val file = dir.createFile("application/zip", "fitbook-" + date + ".zip")
                                ?: return "retry"
                        incompleteFile = file
                        Log.d(BACKUP_LOG_TAG, "file.uri=" + file.uri)
                        val output = applicationContext.contentResolver.openOutputStream(file.uri)
                                ?: return "retry"
                        output.use { stream ->
                                BufferedInputStream(File(path).inputStream()).use { input ->
                                        input.copyTo(stream)
                                }
                        }
                        incompleteFile = null
                        BackupNotifications.show(applicationContext, dir, file)
                        return "done"
                } catch (e: SecurityException) {
                        Log.e(BACKUP_LOG_TAG, "Lost access to backup directory", e)
                        return "no_access"
                } catch (e: Exception) {
                        Log.e(BACKUP_LOG_TAG, "Error during backup: " + e.message, e)
                        return "retry"
                } finally {
                        removeIncompleteBackup(incompleteFile)
                }
        }

        private fun removeIncompleteBackup(file: DocumentFile?) {
                if (file == null) return
                try {
                        file.delete()
                } catch (e: SecurityException) {
                        Log.w(BACKUP_LOG_TAG, "Could not remove incomplete backup", e)
                } catch (e: IllegalArgumentException) {
                        Log.w(BACKUP_LOG_TAG, "Could not remove incomplete backup", e)
                }
        }
}

private object BackupNotifications {
        fun show(
                context: Context,
                dir: DocumentFile,
                file: DocumentFile
        ) {
                // Denying notifications must not prevent the actual data backup.
                if (!areBackupNotificationsAllowed(context)) return

                val manager = NotificationManagerCompat.from(context)
                createBackupNotificationChannel(context, manager)
                val notification = buildBackupNotification(context, dir, file).build()
                try {
                        manager.notify(2, notification)
                } catch (e: SecurityException) {
                        Log.w(BACKUP_LOG_TAG, "Backup saved, but notification blocked", e)
                }
        }

        private fun areBackupNotificationsAllowed(context: Context): Boolean =
                Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                        ActivityCompat.checkSelfPermission(
                                context,
                                Manifest.permission.POST_NOTIFICATIONS
                        ) == PackageManager.PERMISSION_GRANTED

        private fun createBackupNotificationChannel(
                context: Context,
                manager: NotificationManagerCompat
        ) {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
                val channel = NotificationChannel(
                        BACKUP_CHANNEL_ID,
                        context.getString(R.string.backup_channel_name),
                        NotificationManager.IMPORTANCE_DEFAULT
                )
                channel.description = context.getString(R.string.backup_channel_description)
                manager.createNotificationChannel(channel)
        }

        private fun buildBackupNotification(
                context: Context,
                dir: DocumentFile,
                file: DocumentFile
        ): NotificationCompat.Builder {
                val openIntent = Intent().apply {
                        action = Intent.ACTION_GET_CONTENT
                        setDataAndType(dir.uri, "*/*")
                }
                val pendingOpen = PendingIntent.getActivity(
                        context, 0, openIntent, PendingIntent.FLAG_IMMUTABLE
                )

                val shareIntent = Intent().apply {
                        action = Intent.ACTION_SEND
                        putExtra(Intent.EXTRA_STREAM, file.uri)
                        type = "application/zip"
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                val pendingShare = PendingIntent.getActivity(
                        context, 0, shareIntent, PendingIntent.FLAG_IMMUTABLE
                )

                return NotificationCompat.Builder(context, BACKUP_CHANNEL_ID)
                        .setSmallIcon(R.drawable.baseline_download_24)
                        .setAutoCancel(true)
                        .setContentText(file.name)
                        .setContentTitle(context.getString(R.string.backup_success_title))
                        .setContentIntent(pendingOpen)
                        .addAction(
                                R.drawable.baseline_download_24,
                                context.getString(R.string.share),
                                pendingShare
                        )
        }
}
