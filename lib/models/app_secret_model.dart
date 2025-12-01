import 'package:cloud_firestore/cloud_firestore.dart';

/// App Secrets Model (Sensitive Data - Admin Only)
class AppSecretModel {
  final String appId;
  final String adminUsername;
  final String adminPassword;

  AppSecretModel({
    required this.appId,
    required this.adminUsername,
    required this.adminPassword,
  });

  // From Firestore
  factory AppSecretModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppSecretModel(
      appId: data['appId'] ?? '',
      adminUsername: data['adminUsername'] ?? '',
      adminPassword: data['adminPassword'] ?? '',
    );
  }

  // To Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'appId': appId,
      'adminUsername': adminUsername,
      'adminPassword': adminPassword,
    };
  }

  // Copy with
  AppSecretModel copyWith({
    String? appId,
    String? adminUsername,
    String? adminPassword,
  }) {
    return AppSecretModel(
      appId: appId ?? this.appId,
      adminUsername: adminUsername ?? this.adminUsername,
      adminPassword: adminPassword ?? this.adminPassword,
    );
  }
}
