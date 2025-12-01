import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/app_model.dart';
import '../models/app_secret_model.dart';
import '../models/project_bucket_model.dart';
import '../constants/app_constants.dart';

/// Firestore Service for App Management
class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // ==================== APP OPERATIONS ====================

  // Get all apps as stream (real-time)
  Stream<List<AppModel>> getAppsStream() {
    return _firestore
        .collection(AppConstants.appsCollection)
        .orderBy('name')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => AppModel.fromFirestore(doc)).toList());
  }

  // Get single app by ID
  Future<AppModel?> getAppById(String appId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.appsCollection)
          .doc(appId)
          .get();

      if (doc.exists) {
        return AppModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get app: ${e.toString()}');
    }
  }

  // Add new app
  Future<String> addApp({
    required AppModel app,
    AppSecretModel? secret,
  }) async {
    try {
      // Add app to apps collection
      final docRef = await _firestore
          .collection(AppConstants.appsCollection)
          .add(app.toFirestore());

      // If secrets provided, add to app_secrets collection
      if (secret != null) {
        await _firestore
            .collection(AppConstants.appSecretsCollection)
            .doc(docRef.id)
            .set(secret.copyWith(appId: docRef.id).toFirestore());
      }

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add app: ${e.toString()}');
    }
  }

  // Update app
  Future<void> updateApp({
    required String appId,
    required AppModel app,
    AppSecretModel? secret,
  }) async {
    try {
      // Update app in apps collection
      await _firestore
          .collection(AppConstants.appsCollection)
          .doc(appId)
          .update(app.toFirestore());

      // Update secrets if provided
      if (secret != null) {
        await _firestore
            .collection(AppConstants.appSecretsCollection)
            .doc(appId)
            .set(secret.toFirestore(), SetOptions(merge: true));
      }
    } catch (e) {
      throw Exception('Failed to update app: ${e.toString()}');
    }
  }

  // Delete app
  Future<void> deleteApp(String appId) async {
    try {
      // Delete from apps collection
      await _firestore
          .collection(AppConstants.appsCollection)
          .doc(appId)
          .delete();

      // Delete from app_secrets collection
      await _firestore
          .collection(AppConstants.appSecretsCollection)
          .doc(appId)
          .delete();

      // Note: Files in storage should also be deleted
      // This is handled separately in deleteAppFiles method
    } catch (e) {
      throw Exception('Failed to delete app: ${e.toString()}');
    }
  }

  // Get app secrets (Admin only)
  Future<AppSecretModel?> getAppSecret(String appId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.appSecretsCollection)
          .doc(appId)
          .get();

      if (doc.exists) {
        return AppSecretModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get app secret: ${e.toString()}');
    }
  }

  // ==================== USER OPERATIONS ====================

  // Get all users
  Stream<List<Map<String, dynamic>>> getUsersStream() {
    return _firestore
        .collection(AppConstants.usersCollection)
        .orderBy('email')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => {
                  'uid': doc.id,
                  ...doc.data(),
                })
            .toList());
  }

  // ==================== STORAGE OPERATIONS ====================

  // Upload app icon
  Future<String> uploadAppIcon(File file, String fileName) async {
    try {
      final ref = _storage.ref().child('${AppConstants.appIconsPath}/$fileName');
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload app icon: ${e.toString()}');
    }
  }

  // Upload APK file
  Future<String> uploadApk(
    File file,
    String fileName,
    Function(double)? onProgress,
  ) async {
    try {
      final ref = _storage.ref().child('${AppConstants.apkFilesPath}/$fileName');
      final uploadTask = ref.putFile(file);

      // Listen to progress
      if (onProgress != null) {
        uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
          final progress = snapshot.bytesTransferred / snapshot.totalBytes;
          onProgress(progress);
        });
      }

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload APK: ${e.toString()}');
    }
  }

  // Delete app files from storage
  Future<void> deleteAppFiles({
    String? iconUrl,
    String? apkUrl,
  }) async {
    try {
      if (iconUrl != null && iconUrl.isNotEmpty) {
        final iconRef = _storage.refFromURL(iconUrl);
        await iconRef.delete();
      }

      if (apkUrl != null && apkUrl.isNotEmpty) {
        final apkRef = _storage.refFromURL(apkUrl);
        await apkRef.delete();
      }
    } catch (e) {
      // Silently fail if files don't exist
      // Error: ${e.toString()}
    }
  }

  // ==================== PROJECT BUCKET OPERATIONS ====================

  // Get all buckets as stream (real-time)
  Stream<List<ProjectBucketModel>> getBucketsStream() {
    return _firestore
        .collection(AppConstants.bucketsCollection)
        .orderBy('name')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ProjectBucketModel.fromFirestore(doc)).toList());
  }

  // Add new bucket
  Future<String> addBucket(ProjectBucketModel bucket) async {
    try {
      final docRef = await _firestore
          .collection(AppConstants.bucketsCollection)
          .add(bucket.toFirestore());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add bucket: ${e.toString()}');
    }
  }

  // Update bucket
  Future<void> updateBucket(String bucketId, ProjectBucketModel bucket) async {
    try {
      await _firestore
          .collection(AppConstants.bucketsCollection)
          .doc(bucketId)
          .update(bucket.toFirestore());
    } catch (e) {
      throw Exception('Failed to update bucket: ${e.toString()}');
    }
  }

  // Delete bucket (only if no apps assigned)
  Future<void> deleteBucket(String bucketId) async {
    try {
      // Check if any apps are using this bucket
      final appsSnapshot = await _firestore
          .collection(AppConstants.appsCollection)
          .where('bucketId', isEqualTo: bucketId)
          .limit(1)
          .get();

      if (appsSnapshot.docs.isNotEmpty) {
        throw Exception('Cannot delete bucket: Apps are still assigned to this bucket');
      }

      await _firestore
          .collection(AppConstants.bucketsCollection)
          .doc(bucketId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete bucket: ${e.toString()}');
    }
  }

  // Get bucket by ID
  Future<ProjectBucketModel?> getBucketById(String bucketId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.bucketsCollection)
          .doc(bucketId)
          .get();

      if (doc.exists) {
        return ProjectBucketModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get bucket: ${e.toString()}');
    }
  }

  // Check if bucket name already exists
  Future<bool> bucketNameExists(String name, {String? excludeId}) async {
    try {
      var query = _firestore
          .collection(AppConstants.bucketsCollection)
          .where('name', isEqualTo: name)
          .limit(1);

      final snapshot = await query.get();
      
      if (snapshot.docs.isEmpty) {
        return false;
      }

      // If excluding an ID (for edits), check if the found doc is not the excluded one
      if (excludeId != null && snapshot.docs.first.id == excludeId) {
        return false;
      }

      return true;
    } catch (e) {
      throw Exception('Failed to check bucket name: ${e.toString()}');
    }
  }

  // Get count of apps in a bucket
  Future<int> getAppCountByBucket(String bucketId) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.appsCollection)
          .where('bucketId', isEqualTo: bucketId)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Update bucket name in all apps (when bucket is renamed)
  Future<void> updateBucketNameInApps(String bucketId, String newBucketName) async {
    try {
      final appsSnapshot = await _firestore
          .collection(AppConstants.appsCollection)
          .where('bucketId', isEqualTo: bucketId)
          .get();

      final batch = _firestore.batch();

      for (var doc in appsSnapshot.docs) {
        batch.update(doc.reference, {'bucketName': newBucketName});
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to update bucket name in apps: ${e.toString()}');
    }
  }

  // Migrate apps without bucket to a specific bucket
  Future<int> migrateAppsToBucket(String bucketId, String bucketName) async {
    try {
      // Get all apps
      final snapshot = await _firestore.collection(AppConstants.appsCollection).get();
      
      final batch = _firestore.batch();
      int count = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        // Check if bucketId is missing
        if (data['bucketId'] == null || data['bucketId'] == '') {
          batch.update(doc.reference, {
            'bucketId': bucketId,
            'bucketName': bucketName,
          });
          count++;
        }
      }

      if (count > 0) {
        await batch.commit();
      }
      
      return count;
    } catch (e) {
      throw Exception('Failed to migrate apps: ${e.toString()}');
    }
  }
}
