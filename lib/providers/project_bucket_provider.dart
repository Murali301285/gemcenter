import 'package:flutter/foundation.dart';
import '../models/project_bucket_model.dart';
import '../services/firestore_service.dart';

/// Project Bucket Management Provider
class ProjectBucketProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<ProjectBucketModel> _buckets = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<ProjectBucketModel> get buckets => _buckets;
  List<ProjectBucketModel> get activeBuckets => 
      _buckets.where((b) => b.isActive).toList();
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Initialize and listen to buckets stream
  void initializeBucketsStream() {
    _firestoreService.getBucketsStream().listen(
      (buckets) {
        _buckets = buckets;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = error.toString();
        notifyListeners();
      },
    );
  }

  /// Add new bucket
  Future<bool> addBucket({
    required String name,
    required String remarks,
    required String createdBy,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Check if name already exists
      final exists = await _firestoreService.bucketNameExists(name);
      if (exists) {
        _errorMessage = 'Bucket name already exists';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final bucket = ProjectBucketModel(
        id: '',
        name: name.trim(),
        remarks: remarks.trim(),
        isActive: true,
        createdAt: DateTime.now(),
        createdBy: createdBy,
      );

      await _firestoreService.addBucket(bucket);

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

  /// Update bucket
  Future<bool> updateBucket({
    required String bucketId,
    required String name,
    required String remarks,
    required bool isActive,
    required String updatedBy,
    ProjectBucketModel? originalBucket,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Check if name already exists (excluding current bucket)
      final exists = await _firestoreService.bucketNameExists(
        name,
        excludeId: bucketId,
      );
      if (exists) {
        _errorMessage = 'Bucket name already exists';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final bucket = originalBucket ?? _buckets.firstWhere((b) => b.id == bucketId);
      
      final updatedBucket = bucket.copyWith(
        name: name.trim(),
        remarks: remarks.trim(),
        isActive: isActive,
        updatedAt: DateTime.now(),
        updatedBy: updatedBy,
      );

      await _firestoreService.updateBucket(bucketId, updatedBucket);

      // If name changed, update all apps
      if (bucket.name != name.trim()) {
        await _firestoreService.updateBucketNameInApps(bucketId, name.trim());
      }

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

  /// Delete bucket (only if no apps assigned)
  Future<bool> deleteBucket(String bucketId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _firestoreService.deleteBucket(bucketId);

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

  /// Get app count for a bucket
  Future<int> getAppCount(String bucketId) async {
    try {
      return await _firestoreService.getAppCountByBucket(bucketId);
    } catch (e) {
      return 0;
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Migrate apps without bucket to a default bucket
  Future<int> migrateAppsToDefaultBucket(String userEmail) async {
    try {
      _isLoading = true;
      notifyListeners();

      // 1. Check if "Uncategorized" bucket exists, if not create it
      String defaultBucketId;
      String defaultBucketName = 'Uncategorized';
      
      // Use case-insensitive check
      final existingBucket = _buckets.where(
        (b) => b.name.toLowerCase() == defaultBucketName.toLowerCase()
      ).firstOrNull;
      
      if (existingBucket != null) {
        defaultBucketId = existingBucket.id;
        defaultBucketName = existingBucket.name; // Use exact casing
      } else {
        // Create it
        final bucket = ProjectBucketModel(
          id: '',
          name: defaultBucketName,
          remarks: 'Default bucket for migrated apps',
          isActive: true,
          createdAt: DateTime.now(),
          createdBy: userEmail,
        );
        defaultBucketId = await _firestoreService.addBucket(bucket);
      }

      // 2. Migrate apps
      final count = await _firestoreService.migrateAppsToBucket(defaultBucketId, defaultBucketName);

      _isLoading = false;
      notifyListeners();
      return count;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return -1;
    }
  }
}
