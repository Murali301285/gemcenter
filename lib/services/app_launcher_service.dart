import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/app_model.dart';
import '../constants/app_constants.dart';

/// App Launcher Service - Implements Smart Launch Logic
class AppLauncherService {
  final Dio _dio = Dio();

  /// Smart Launch: Decides action based on platform and app type
  Future<LaunchResult> launchApp(AppModel app) async {
    // Determine current platform
    final bool isWebPlatform = kIsWeb;
    final bool isMobilePlatform = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

    // Smart Launch Logic
    if (isWebPlatform && app.isWebApp) {
      // Web Browser + Web App -> Open in new tab
      return await _openWebUrl(app.webUrl!);
    } else if (isWebPlatform && app.isMobileApp) {
      // Web Browser + Mobile App -> Block with message
      return LaunchResult(
        success: false,
        message: AppConstants.mobileAppOnWebMessage,
        action: LaunchAction.blocked,
      );
    } else if (isMobilePlatform && app.isWebApp) {
      // Android Mobile + Web App -> Open in system browser
      return await _openWebUrl(app.webUrl!);
    } else if (isMobilePlatform && app.isMobileApp) {
      // Android Mobile + Mobile App -> Download and install
      return await _downloadAndInstallApk(app.apkUrl!, app.name);
    }

    return LaunchResult(
      success: false,
      message: 'Unsupported platform or app type',
      action: LaunchAction.error,
    );
  }

  /// Open web URL in browser/new tab
  Future<LaunchResult> _openWebUrl(String url) async {
    try {
      // Ensure URL has protocol
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'http://$url';
      }

      final Uri uri = Uri.parse(url);
      
      if (await canLaunchUrl(uri)) {
        final launched = await launchUrl(
          uri,
          mode: kIsWeb 
              ? LaunchMode.externalApplication // New tab on web
              : LaunchMode.externalApplication, // System browser on mobile
        );

        if (launched) {
          return LaunchResult(
            success: true,
            message: 'App opened successfully',
            action: LaunchAction.openedUrl,
          );
        }
      }

      return LaunchResult(
        success: false,
        message: 'Could not launch URL',
        action: LaunchAction.error,
      );
    } catch (e) {
      return LaunchResult(
        success: false,
        message: 'Error launching URL: ${e.toString()}',
        action: LaunchAction.error,
      );
    }
  }

  /// Download APK and prompt installation (Android only)
  Future<LaunchResult> _downloadAndInstallApk(String apkUrl, String appName) async {
    try {
      // Request storage permission
      final permissionStatus = await Permission.storage.request();
      if (!permissionStatus.isGranted) {
        // Try with manageExternalStorage for Android 11+
        final managePermission = await Permission.manageExternalStorage.request();
        if (!managePermission.isGranted) {
          return LaunchResult(
            success: false,
            message: 'Storage permission denied',
            action: LaunchAction.error,
          );
        }
      }

      // Get download directory
      Directory? directory;
      if (Platform.isAndroid) {
        directory = await getExternalStorageDirectory();
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (directory == null) {
        return LaunchResult(
          success: false,
          message: 'Could not access storage',
          action: LaunchAction.error,
        );
      }

      // Create file path
      final fileName = '${appName.replaceAll(' ', '_')}.apk';
      final filePath = '${directory.path}/$fileName';

      // Download APK with progress
      await _dio.download(
        apkUrl,
        filePath,
        onReceiveProgress: (received, total) {
          // Progress tracking - can be used with callback if needed
          if (total != -1) {
            // final progress = (received / total * 100).toStringAsFixed(0);
            // Progress can be reported via callback
          }
        },
      );

      // Open APK for installation
      final file = File(filePath);
      if (await file.exists()) {
        final uri = Uri.file(filePath);
        await launchUrl(uri, mode: LaunchMode.externalApplication);

        return LaunchResult(
          success: true,
          message: 'APK downloaded. Please install.',
          action: LaunchAction.downloadedApk,
          filePath: filePath,
        );
      }

      return LaunchResult(
        success: false,
        message: 'Download failed',
        action: LaunchAction.error,
      );
    } catch (e) {
      return LaunchResult(
        success: false,
        message: 'Error downloading APK: ${e.toString()}',
        action: LaunchAction.error,
      );
    }
  }
}

/// Launch Action Types
enum LaunchAction {
  openedUrl,
  downloadedApk,
  blocked,
  error,
}

/// Launch Result Model
class LaunchResult {
  final bool success;
  final String message;
  final LaunchAction action;
  final String? filePath;

  LaunchResult({
    required this.success,
    required this.message,
    required this.action,
    this.filePath,
  });
}
