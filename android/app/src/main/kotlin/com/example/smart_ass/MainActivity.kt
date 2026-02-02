package com.example.smart_ass

import android.app.WallpaperManager
import android.graphics.BitmapFactory
import android.os.Build
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.smart_ass/wallpaper"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {
            call, result ->
            if (call.method == "setWallpaper") {
                val path = call.argument<String>("path")
                val location = call.argument<Int>("location") // 1 for home, 2 for lock, 3 for both

                if (path != null) {
                    val success = setWallpaper(path, location ?: 1)
                    if (success) {
                        result.success("Wallpaper Set Successfully")
                    } else {
                        result.error("UNAVAILABLE", "Could not set wallpaper.", null)
                    }
                } else {
                    result.error("INVALID_ARGUMENT", "Path cannot be null", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun setWallpaper(path: String, location: Int): Boolean {
        val wallpaperManager = WallpaperManager.getInstance(context)
        val file = File(path)
        if (!file.exists()) return false

        return try {
            val bitmap = BitmapFactory.decodeFile(file.absolutePath)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                if (location == 1) {
                    wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_SYSTEM)
                } else if (location == 2) {
                    wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_LOCK)
                } else {
                    wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_SYSTEM)
                    wallpaperManager.setBitmap(bitmap, null, true, WallpaperManager.FLAG_LOCK)
                }
            } else {
                wallpaperManager.setBitmap(bitmap)
            }
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }
}
