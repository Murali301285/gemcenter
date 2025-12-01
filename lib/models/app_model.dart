import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/app_constants.dart';

class AppModel {
  final String id;
  final String name;
  final String description;
  final String iconUrl;
  final List<String> types; // Multi-select: ['WEB', 'MOBILE']
  final String? webUrl;
  final String? apkUrl; // Deprecated - kept for backward compatibility
  final List<AppApk> apks; // New: Multiple APK files
  final String techStack;
  final String customer;
  final DateTime createdAt;
  final DateTime? deployedOn; // When app was deployed
  final String? gitRepoUrl; // Git repository URL
  final String? ownerId; // User ID of the owner
  final String? ownerEmail; // Email of the owner
  final List<String> teamMembers; // List of team member names
  final List<AppDocument> documents; // Uploaded documents
  final List<AppUpdate> updates; // Updates/developments log
  final String? bucketId; // Project bucket ID
  final String? bucketName; // Project bucket name (for performance)

  AppModel({
    required this.id,
    required this.name,
    required this.description,
    required this.iconUrl,
    required this.types,
    this.webUrl,
    this.apkUrl, // Deprecated
    this.apks = const [], // New
    required this.techStack,
    required this.customer,
    required this.createdAt,
    this.deployedOn,
    this.gitRepoUrl,
    this.ownerId,
    this.ownerEmail,
    this.teamMembers = const [],
    this.documents = const [],
    this.updates = const [],
    this.bucketId,
    this.bucketName,
  });

  // Helper methods
  bool get isWebApp => types.contains(AppConstants.appTypeWeb);
  bool get isMobileApp => types.contains(AppConstants.appTypeMobile);
  bool get isBothTypes => types.length > 1;

  // Firestore serialization
  factory AppModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      iconUrl: data['iconUrl'] ?? '',
      types: List<String>.from(data['types'] ?? [AppConstants.appTypeWeb]),
      webUrl: data['webUrl'],
      apkUrl: data['apkUrl'],
      techStack: data['techStack'] ?? '',
      customer: data['customer'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      deployedOn: data['deployedOn'] != null 
          ? (data['deployedOn'] as Timestamp).toDate() 
          : null,
      gitRepoUrl: data['gitRepoUrl'],
      ownerId: data['ownerId'],
      ownerEmail: data['ownerEmail'],
      teamMembers: List<String>.from(data['teamMembers'] ?? []),
      documents: (data['documents'] as List<dynamic>?)
              ?.map((doc) => AppDocument.fromMap(doc as Map<String, dynamic>))
              .toList() ??
          [],
      updates: (data['updates'] as List<dynamic>?)
              ?.map((update) => AppUpdate.fromMap(update as Map<String, dynamic>))
              .toList() ??
          [],
      apks: (data['apks'] as List<dynamic>?)
              ?.map((apk) => AppApk.fromMap(apk as Map<String, dynamic>))
              .toList() ??
          [],
      bucketId: data['bucketId'],
      bucketName: data['bucketName'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'iconUrl': iconUrl,
      'types': types,
      'webUrl': webUrl,
      'apkUrl': apkUrl,
      'techStack': techStack,
      'customer': customer,
      'createdAt': Timestamp.fromDate(createdAt),
      'deployedOn': deployedOn != null ? Timestamp.fromDate(deployedOn!) : null,
      'gitRepoUrl': gitRepoUrl,
      'ownerId': ownerId,
      'ownerEmail': ownerEmail,
      'teamMembers': teamMembers,
      'documents': documents.map((doc) => doc.toMap()).toList(),
      'updates': updates.map((update) => update.toMap()).toList(),
      'apks': apks.map((apk) => apk.toMap()).toList(),
      'bucketId': bucketId,
      'bucketName': bucketName,
    };
  }

  AppModel copyWith({
    String? id,
    String? name,
    String? description,
    String? iconUrl,
    List<String>? types,
    String? webUrl,
    String? apkUrl,
    List<AppApk>? apks,
    String? techStack,
    String? customer,
    DateTime? createdAt,
    DateTime? deployedOn,
    String? gitRepoUrl,
    String? ownerId,
    String? ownerEmail,
    List<String>? teamMembers,
    List<AppDocument>? documents,
    List<AppUpdate>? updates,
    String? bucketId,
    String? bucketName,
  }) {
    return AppModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconUrl: iconUrl ?? this.iconUrl,
      types: types ?? this.types,
      webUrl: webUrl ?? this.webUrl,
      apkUrl: apkUrl ?? this.apkUrl,
      apks: apks ?? this.apks,
      techStack: techStack ?? this.techStack,
      customer: customer ?? this.customer,
      createdAt: createdAt ?? this.createdAt,
      deployedOn: deployedOn ?? this.deployedOn,
      gitRepoUrl: gitRepoUrl ?? this.gitRepoUrl,
      ownerId: ownerId ?? this.ownerId,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      teamMembers: teamMembers ?? this.teamMembers,
      documents: documents ?? this.documents,
      updates: updates ?? this.updates,
      bucketId: bucketId ?? this.bucketId,
      bucketName: bucketName ?? this.bucketName,
    );
  }
}

// Document Model
class AppDocument {
  final String id;
  final String fileName;
  final String fileUrl;
  final String fileType; // pdf, doc, image
  final int fileSizeBytes;
  final String remarks;
  final DateTime uploadedAt;
  final String uploadedBy;

  AppDocument({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    required this.fileType,
    required this.fileSizeBytes,
    required this.remarks,
    required this.uploadedAt,
    required this.uploadedBy,
  });

  factory AppDocument.fromMap(Map<String, dynamic> map) {
    return AppDocument(
      id: map['id'] ?? '',
      fileName: map['fileName'] ?? '',
      fileUrl: map['fileUrl'] ?? '',
      fileType: map['fileType'] ?? '',
      fileSizeBytes: map['fileSizeBytes'] ?? 0,
      remarks: map['remarks'] ?? '',
      uploadedAt: (map['uploadedAt'] as Timestamp).toDate(),
      uploadedBy: map['uploadedBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'fileSizeBytes': fileSizeBytes,
      'remarks': remarks,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'uploadedBy': uploadedBy,
    };
  }
}

// Update/Activity Model
class AppUpdate {
  final String id;
  final String type; // Update, Bug Fix, Feature, Feedback
  final String description;
  final DateTime timestamp;
  final String addedBy;

  AppUpdate({
    required this.id,
    required this.type,
    required this.description,
    required this.timestamp,
    required this.addedBy,
  });

  factory AppUpdate.fromMap(Map<String, dynamic> map) {
    return AppUpdate(
      id: map['id'] ?? '',
      type: map['type'] ?? 'Update',
      description: map['description'] ?? '',
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      addedBy: map['addedBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'description': description,
      'timestamp': Timestamp.fromDate(timestamp),
      'addedBy': addedBy,
    };
  }
}

// APK File Model
class AppApk {
  final String id;
  final String fileName;
  final String fileUrl;
  final int fileSizeBytes;
  final String remarks;
  final String version; // APK version (optional)
  final DateTime uploadedAt;
  final String uploadedBy;

  AppApk({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    required this.fileSizeBytes,
    this.remarks = '',
    this.version = '',
    required this.uploadedAt,
    required this.uploadedBy,
  });

  factory AppApk.fromMap(Map<String, dynamic> map) {
    return AppApk(
      id: map['id'] ?? '',
      fileName: map['fileName'] ?? '',
      fileUrl: map['fileUrl'] ?? '',
      fileSizeBytes: map['fileSizeBytes'] ?? 0,
      remarks: map['remarks'] ?? '',
      version: map['version'] ?? '',
      uploadedAt: (map['uploadedAt'] as Timestamp).toDate(),
      uploadedBy: map['uploadedBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileSizeBytes': fileSizeBytes,
      'remarks': remarks,
      'version': version,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'uploadedBy': uploadedBy,
    };
  }
}
