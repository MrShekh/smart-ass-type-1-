package com.example.smart_ass

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.WallpaperManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import androidx.annotation.NonNull
import androidx.core.app.NotificationCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Calendar

class MainActivity: FlutterActivity() {
    private val ASSISTANT_CHANNEL = "com.example.smart_ass/assistant"
    private val NOTIFICATION_CHANNEL = "com.example.smart_ass/notifications"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Assistant channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ASSISTANT_CHANNEL).setMethodCallHandler {
            call, result ->
            if (call.method == "startService") {
                val serviceIntent = Intent(this, AssistantService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    startForegroundService(serviceIntent)
                } else {
                    startService(serviceIntent)
                }
                result.success("Service Started")
            } else if (call.method == "openApp") {
                val packageName = call.argument<String>("packageName")
                if (packageName != null) {
                    val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
                    if (launchIntent != null) {
                        startActivity(launchIntent)
                        result.success("App Launched")
                    } else {
                        result.error("APP_NOT_FOUND", "App not found: $packageName", null)
                    }
                } else {
                    result.error("INVALID_ARG", "Package name is null", null)
                }
            } else if (call.method == "searchInApp") {
                 val packageName = call.argument<String>("packageName")
                 val query = call.argument<String>("query")
                 if (packageName == "com.google.android.youtube") {
                     val intent = Intent(Intent.ACTION_SEARCH)
                     intent.setPackage("com.google.android.youtube")
                     intent.putExtra("query", query)
                     intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                     try {
                         startActivity(intent)
                         result.success("Search Initiated")
                     } catch (e: Exception) {
                         // Fallback to View Intent if Search Intent fails
                         try {
                              val webIntent = Intent(Intent.ACTION_VIEW, android.net.Uri.parse("https://www.youtube.com/results?search_query=$query"))
                              startActivity(webIntent)
                              result.success("Search Initiated via Web Fallback")
                         } catch (e2: Exception) {
                             result.error("SEARCH_FAILED", e.message, null)
                         }
                     }
                 } else if (packageName == "com.spotify.music") {
                      // Spotify Search Intent
                      val intent = Intent(Intent.ACTION_VIEW, android.net.Uri.parse("spotify:search:$query"))
                      intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                      try {
                          startActivity(intent)
                           result.success("Spotify Search Initiated")
                      } catch (e: Exception) {
                          result.error("SEARCH_FAILED", e.message, null)
                      }
                 } else {
                     result.notImplemented()
                 }
            } else if (call.method == "callPhone") {
                val number = call.argument<String>("number")
                if (number != null) {
                    val intent = Intent(Intent.ACTION_CALL, android.net.Uri.parse("tel:$number"))
                     if (checkSelfPermission(android.Manifest.permission.CALL_PHONE) == android.content.pm.PackageManager.PERMISSION_GRANTED) {
                         startActivity(intent)
                         result.success("Call Initiated")
                     } else {
                         result.error("PERMISSION_DENIED", "Call permission not granted", null)
                     }
                }
            } else if (call.method == "sendWhatsApp") {
                val phone = call.argument<String>("phone")
                val message = call.argument<String>("message") ?: ""
                val isBusiness = call.argument<Boolean>("business") ?: false
                val pkg = if (isBusiness) "com.whatsapp.w4b" else "com.whatsapp"
                
                try {
                    val url = "https://api.whatsapp.com/send?phone=$phone&text=$message"
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        data = android.net.Uri.parse(url)
                        setPackage(pkg)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(intent)
                    result.success("WhatsApp Opened")
                } catch (e: Exception) {
                     // Fallback if specific package fails (maybe try the other one or generic?)
                     result.error("WA_ERROR", "Could not open WhatsApp ($pkg). Is it installed?", e.message)
                }
            } else if (call.method == "openUrl") {
                 val url = call.argument<String>("url")
                 if (url != null) {
                     val intent = Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url))
                     startActivity(intent)
                     result.success("URL Opened")
                 }
            } else {
                result.notImplemented()
            }
        }

        // Notification channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIFICATION_CHANNEL).setMethodCallHandler {
            call, result ->
            when (call.method) {
                "scheduleNotification" -> {
                    val id = call.argument<Int>("id") ?: 0
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val dayOfWeek = call.argument<Int>("dayOfWeek") ?: 1
                    val hour = call.argument<Int>("hour") ?: 9
                    val minute = call.argument<Int>("minute") ?: 0
                    
                    scheduleNotification(id, title, body, dayOfWeek, hour, minute)
                    result.success("Notification scheduled")
                }
                "cancelAll" -> {
                    val ids = call.argument<List<Int>>("ids") ?: emptyList()
                    cancelNotifications(ids)
                    result.success("Notifications canceled")
                }
                else -> result.notImplemented()
            }
        }
        
        createNotificationChannel()
        checkIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        checkIntent(intent)
    }

    private fun checkIntent(intent: Intent) {
        if (intent.action == AssistantService.ACTION_TRIGGER) {
             flutterEngine?.dartExecutor?.binaryMessenger?.let {
                MethodChannel(it, ASSISTANT_CHANNEL).invokeMethod("triggerAssistant", null)
            }
        }
    }

    private fun setWallpaper(path: String, location: Int): Boolean {
        val wallpaperManager = WallpaperManager.getInstance(context)
        val file = File(path)
        
        println("SmartAss: Setting wallpaper from path: $path, location: $location")

        if (!file.exists()) {
            println("SmartAss: File does not exist at path: $path")
            return false
        }

        return try {
            val bitmap = BitmapFactory.decodeFile(file.absolutePath)
            if (bitmap == null) {
                println("SmartAss: Failed to decode bitmap from file.")
                return false
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                when (location) {
                    1 -> wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_SYSTEM)
                    2 -> wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_LOCK)
                    else -> {
                        wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_SYSTEM)
                        wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_LOCK)
                    }
                }
            } else {
                wallpaperManager.setBitmap(bitmap)
            }
            true
        } catch (e: Exception) {
            e.printStackTrace()
            println("SmartAss: Exception setting wallpaper: ${e.message}")
            false
        }
    }
    
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "lecture_channel",
                "Lectures",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications for lectures"
            }
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    private fun scheduleNotification(id: Int, title: String, body: String, dayOfWeek: Int, hour: Int, minute: Int) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, NotificationReceiver::class.java).apply {
            putExtra("id", id)
            putExtra("title", title)
            putExtra("body", body)
        }
        
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        val calendar = Calendar.getInstance().apply {
            // Fix Day Mapping:
            // Flutter: 1=Mon, 2=Tue, ..., 6=Sat, 7=Sun
            // Java Calendar: 1=Sun, 2=Mon, ..., 7=Sat
            // Formula: (flutterDay % 7) + 1
            // 1(Mon) % 7 + 1 = 2 (Calendar.MONDAY)
            // 7(Sun) % 7 + 1 = 1 (Calendar.SUNDAY)
            val javaDay = (dayOfWeek % 7) + 1
            set(Calendar.DAY_OF_WEEK, javaDay)
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            
            if (timeInMillis < System.currentTimeMillis()) {
                println("SmartAss: Time $timeInMillis is in the past. Scheduling for next week.")
                add(Calendar.WEEK_OF_YEAR, 1)
            }
            println("SmartAss: Scheduling alarm for: ${time}")
        }
        
        alarmManager.setRepeating(
            AlarmManager.RTC_WAKEUP,
            calendar.timeInMillis,
            AlarmManager.INTERVAL_DAY * 7,
            pendingIntent
        )
    }
    
    private fun cancelNotifications(ids: List<Int>) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (id in ids) {
            val intent = Intent(this, NotificationReceiver::class.java)
            val pendingIntent = PendingIntent.getBroadcast(
                this,
                id,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            pendingIntent?.let { alarmManager.cancel(it) }
        }
    }
}

class NotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("id", 0)
        val title = intent.getStringExtra("title") ?: "Lecture Reminder"
        val body = intent.getStringExtra("body") ?: ""
        
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        
        val notification = NotificationCompat.Builder(context, "lecture_channel")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .build()
        
        notificationManager.notify(id, notification)
    }
}

