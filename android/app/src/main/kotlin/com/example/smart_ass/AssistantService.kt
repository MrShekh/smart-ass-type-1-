package com.example.smart_ass

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

class AssistantService : Service() {

    companion object {
        const val CHANNEL_ID = "smart_ass_service_channel"
        const val NOTIFICATION_ID = 888
        const val ACTION_TRIGGER = "com.example.smart_ass.TRIGGER_ASSISTANT"
    }

    override fun onBind(intent: Intent?): IBinder? {
        return null
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notification = createNotification()
        startForeground(NOTIFICATION_ID, notification)
        return START_STICKY
    }

    private fun createNotification(): Notification {
        // Intent to open Main Activity
        val openIntent = Intent(this, MainActivity::class.java).apply {
            action = ACTION_TRIGGER
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        
        val pendingIntentFlag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }

        val pendingIntent = PendingIntent.getActivity(this, 0, openIntent, pendingIntentFlag)

        // Action Button (Mic)
        // We reuse the same pending intent to open the app directly
        // In a pro app, this might start a minimalist overlay or a speech recognizer service directly
        // But Android limits background microphone access, so bringing app to foreground is safest.

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Smart Ass Active")
            .setContentText("Tap to speak • Always ready")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentIntent(pendingIntent)
            .setPriority(NotificationCompat.PRIORITY_LOW) // Low so it doesn't sound every time
            .addAction(android.R.drawable.ic_btn_speak_now, "Speak", pendingIntent)
            .setOngoing(true)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val serviceChannel = NotificationChannel(
                CHANNEL_ID,
                "Assistant Service Channel",
                NotificationManager.IMPORTANCE_LOW
            )
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(serviceChannel)
        }
    }
}
