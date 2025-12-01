import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/app_model.dart';
import '../models/app_secret_model.dart';
import '../services/firestore_service.dart';

/// App Management Provider
class AppProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<AppModel> _apps = [];
  List<AppModel> _filteredApps = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  double _uploadProgress = 0.0;

  List<AppModel> get apps => _filteredApps;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  double get uploadProgress => _uploadProgress;

  /// Initialize and listen to apps stream
  void initializeAppsStream() {
    _firestoreService.getAppsStream().listen(
      (apps) {
        _apps = apps;
        _applyFilter();
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = error.toString();
        notifyListeners();
      },
    );
  }

  /// Search/Filter apps
  void searchApps(String query) {
    _searchQuery = query;
    _applyFilter();
    notifyListeners();
  }

  /// Apply filter based on search query
  void _applyFilter() {
    if (_searchQuery.isEmpty) {
      _filteredApps = List.from(_apps);
    } else {
      _filteredApps = _apps.where((app) {
        return app.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            app.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            app.customer.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }
  }

  /// Add new app
  Future<bool> addApp({
    required AppModel app,
    AppSecretModel? secret,
    File? iconFile,
    File? apkFile,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _uploadProgress = 0.0;
      notifyListeners();

      // Upload icon if provided
      String? iconUrl;
      if (iconFile != null) {
        final fileName = '${DateTime.now().millisecondsSinceEpoch}_icon.png';
        iconUrl = await _firestoreService.uploadAppIcon(iconFile, fileName);
      }

      // Upload APK if provided
      String? apkUrl;
      if (apkFile != null) {
        final fileName = '${app.name.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.apk';
        apkUrl = await _firestoreService.uploadApk(
          apkFile,
          fileName,
          (progress) {
            _uploadProgress = progress;
            notifyListeners();
          },
        );
      }

      // Create app with uploaded URLs
      final updatedApp = app.copyWith(
        iconUrl: iconUrl ?? app.iconUrl,
        apkUrl: apkUrl ?? app.apkUrl,
      );

      await _firestoreService.addApp(app: updatedApp, secret: secret);

      _isLoading = false;
      _uploadProgress = 0.0;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _uploadProgress = 0.0;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Update app
  Future<bool> updateApp({
    required String appId,
    required AppModel app,
    AppSecretModel? secret,
    File? iconFile,
    File? apkFile,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      _uploadProgress = 0.0;
      notifyListeners();

      // Upload new icon if provided
      String? iconUrl = app.iconUrl;
      if (iconFile != null) {
        final fileName = '${DateTime.now().millisecondsSinceEpoch}_icon.png';
        iconUrl = await _firestoreService.uploadAppIcon(iconFile, fileName);
      }

      // Upload new APK if provided
      String? apkUrl = app.apkUrl;
      if (apkFile != null) {
        final fileName = '${app.name.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.apk';
        apkUrl = await _firestoreService.uploadApk(
          apkFile,
          fileName,
          (progress) {
            _uploadProgress = progress;
            notifyListeners();
          },
        );
      }

      // Update app with new URLs
      final updatedApp = app.copyWith(
        iconUrl: iconUrl,
        apkUrl: apkUrl,
      );

      await _firestoreService.updateApp(
        appId: appId,
        app: updatedApp,
        secret: secret,
      );

      _isLoading = false;
      _uploadProgress = 0.0;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _uploadProgress = 0.0;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Delete app
  Future<bool> deleteApp(AppModel app) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Delete files from storage
      await _firestoreService.deleteAppFiles(
        iconUrl: app.iconUrl,
        apkUrl: app.apkUrl,
      );

      // Delete app from Firestore
      await _firestoreService.deleteApp(app.id);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Get app secret (Admin only)
  Future<AppSecretModel?> getAppSecret(String appId) async {
    try {
      return await _firestoreService.getAppSecret(appId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
