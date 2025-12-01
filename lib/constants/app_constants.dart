/// App-wide constants for Gem Center
class AppConstants {
  // App Info
  static const String appName = 'Gem Center';
  static const String appVersion = '1.0.0';
  
  // User Roles
  static const String roleAdmin = 'admin';
  static const String roleUser = 'user';
  
  // App Types
  static const String appTypeWeb = 'WEB';
  static const String appTypeMobile = 'MOBILE';
  
  // Firestore Collections
  static const String usersCollection = 'users';
  static const String appsCollection = 'apps';
  static const String appSecretsCollection = 'app_secrets';
  static const String bucketsCollection = 'project_buckets';
  
  // Storage Paths
  static const String appIconsPath = 'app_icons';
  static const String apkFilesPath = 'apk_files';
  static const String documentsPath = 'app_documents';
  
  // Error Messages
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String errorNetwork = 'Network error. Please check your connection.';
  static const String errorAuth = 'Authentication failed. Please check your credentials.';
  static const String errorPermission = 'You do not have permission to perform this action.';
  
  // Success Messages
  static const String successLogin = 'Login successful!';
  static const String successAppAdded = 'Application added successfully!';
  static const String successAppUpdated = 'Application updated successfully!';
  static const String successAppDeleted = 'Application deleted successfully!';
  static const String successUserCreated = 'User created successfully!';
  
  // Dialog Messages
  static const String mobileAppOnWebMessage = 
      'Please open Gem Center on your mobile to download this app.';
  
  // Grid Layout
  static const int gridColumnsWeb = 4;
  static const int gridColumnsMobile = 2;
  static const double gridSpacing = 16.0;
  
  // UI Constants
  static const double cardElevation = 2.0;
  static const double borderRadius = 12.0;
  static const int searchDebounceMs = 300;
  
  // Update/Activity Types
  static const String updateTypeUpdate = 'Update';
  static const String updateTypeBugFix = 'Bug Fix';
  static const String updateTypeFeature = 'Feature';
  static const String updateTypeFeedback = 'Feedback';
  
  // Document Upload
  static const int maxFileSizeBytes = 2 * 1024 * 1024; // 2MB
  static const List<String> allowedFileExtensions = [
    'pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'
  ];
}
