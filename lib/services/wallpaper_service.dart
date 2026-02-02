
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart'; // Import for MethodChannel
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class WallpaperService {
  static const platform = MethodChannel('com.example.smart_ass/wallpaper');

  Future<bool> setWallpaperFromWidget(GlobalKey key) async {
    try {
      // 1. Capture the widget as an image
      RenderRepaintBoundary? boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      
      if (boundary == null) return false;

      // Ensure that the boundary has been painted at least once
      if (boundary.debugNeedsPaint) {
        // If it needs paint, wait for the next frame or force a paint if possible
        // But since we are capturing, it usually means it's ready if laid out.
        // Wait a tiny bit just in case.
        await Future.delayed(const Duration(milliseconds: 50));
      }

      ui.Image image = await boundary.toImage(pixelRatio: 3.0); // High quality
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      // 2. Save the image to a temporary file
      final directory = await getApplicationDocumentsDirectory();
      // Use External Storage directory if allowed, so WallpaperManager can definitely read it?
      // Actually, standard WallpaperManager documentation says it needs a bitmap or stream, 
      // passing a file path means we open it.
      // app_flutter directory is private.
      // We might need to write to external cache directory or handle input stream in Native.
      // Let's try to pass the bytes directly? No, passing large bytes over channel can be slow/fail.
      // Let's use getExternalStorageDirectory (Android only)
      
      Directory? extDir;
      if (Platform.isAndroid) {
        extDir = await getExternalStorageDirectory();
      }
      final dirPath = extDir?.path ?? directory.path;
      
      final imagePath = '$dirPath/todo_wallpaper.png';
      final file = File(imagePath);
      await file.writeAsBytes(pngBytes);

      // 3. Set wallpaper via MethodChannel
      try {
        // location: 1 = Home, 2 = Lock, 3 = Both
        // User asked for Lock Screen wallpaper
        final String result = await platform.invokeMethod('setWallpaper', {
          'path': imagePath, 
          'location': 2 
        });
        print("Native response: $result");
        return true;
      } on PlatformException catch (e) {
        print("Failed to set wallpaper: '${e.message}'.");
        return false;
      }

    } catch (e) {
      print("Error in setWallpaperFromWidget: $e");
      return false;
    }
  }

  Future<void> requestPermissions() async {
    // Basic storage permissions
    await Permission.storage.request(); 
    await Permission.manageExternalStorage.request();
  }
}
