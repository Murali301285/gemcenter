# Gem Center - Enterprise Application Portal

A centralized secure portal to catalog, launch, and manage enterprise applications built with Flutter and Firebase.

## 🚀 Features

### Core Functionality
- **Smart Launch System**: Intelligently handles app launching based on platform and app type
  - Web Browser + Web App → Opens in new tab
  - Web Browser + Mobile App → Shows message to use mobile
  - Android Mobile + Web App → Opens in system browser
  - Android Mobile + Mobile App → Downloads and installs APK

### User Features
- ✅ Email/Password Authentication
- ✅ Dashboard with responsive grid layout
- ✅ Real-time app catalog with search/filter
- ✅ App details view with full information
- ✅ Change password functionality
- ✅ Role-based access control

### Admin Features
- ✅ Full CRUD operations for applications
- ✅ User management (create users with roles)
- ✅ Secure credential storage (separate collection)
- ✅ File uploads (App icons and APK files)
- ✅ Upload progress tracking

## 📋 Technology Stack

- **Frontend**: Flutter 3.x (Web + Android)
- **Backend**: Firebase (Serverless)
  - Authentication: Firebase Auth
  - Database: Cloud Firestore
  - Storage: Firebase Storage
  - Functions: Cloud Functions (for production user creation)
- **State Management**: Provider
- **Platform Detection**: Flutter Foundation

## 🏗️ Project Structure

```
lib/
├── constants/
│   └── app_constants.dart          # App-wide constants
├── models/
│   ├── user_model.dart             # User data model
│   ├── app_model.dart              # Application data model
│   └── app_secret_model.dart       # Sensitive credentials model
├── services/
│   ├── auth_service.dart           # Authentication service
│   ├── firestore_service.dart      # Database & storage operations
│   └── app_launcher_service.dart   # Smart launch logic
├── providers/
│   ├── auth_provider.dart          # Auth state management
│   └── app_provider.dart           # App state management
├── screens/
│   ├── login_screen.dart           # Login page
│   ├── home_screen.dart            # Main dashboard
│   └── admin/
│       ├── manage_apps_screen.dart     # App management
│       ├── add_edit_app_screen.dart    # Add/Edit app form
│       └── manage_users_screen.dart    # User management
├── widgets/
│   └── app_card.dart               # App card component
└── main.dart                       # App entry point
```

## 🔧 Setup Instructions

### Prerequisites
- Flutter SDK 3.9.2 or higher
- Firebase account
- Android Studio / VS Code
- Git

### 1. Clone the Repository
```bash
git clone <repository-url>
cd GemCenterAG
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Firebase Setup

#### A. Create Firebase Project
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add Project"
3. Enter project name: "Gem Center"
4. Follow the setup wizard

#### B. Enable Firebase Services
1. **Authentication**:
   - Go to Authentication → Sign-in method
   - Enable "Email/Password"

2. **Firestore Database**:
   - Go to Firestore Database
   - Click "Create database"
   - Start in **production mode** (we'll add rules later)
   - Choose a location

3. **Storage**:
   - Go to Storage
   - Click "Get started"
   - Start in **production mode**

#### C. Register Your Apps

**For Web:**
1. Click "Add app" → Web
2. Register app with nickname "Gem Center Web"
3. Copy the Firebase configuration

**For Android:**
1. Click "Add app" → Android
2. Enter package name: `com.gemcenter.gem_center`
3. Download `google-services.json`
4. Place it in `android/app/`

#### D. Update Firebase Configuration

Open `lib/main.dart` and replace the Firebase options:

```dart
await Firebase.initializeApp(
  options: const FirebaseOptions(
    apiKey: "YOUR_API_KEY",
    authDomain: "YOUR_AUTH_DOMAIN",
    projectId: "YOUR_PROJECT_ID",
    storageBucket: "YOUR_STORAGE_BUCKET",
    messagingSenderId: "YOUR_MESSAGING_SENDER_ID",
    appId: "YOUR_APP_ID",
  ),
);
```

### 4. Firestore Security Rules

Go to Firestore Database → Rules and paste:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper function to check if user is authenticated
    function isAuthenticated() {
      return request.auth != null;
    }
    
    // Helper function to check if user is admin
    function isAdmin() {
      return isAuthenticated() && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    // Users collection - users can read their own data, admins can read all
    match /users/{userId} {
      allow read: if isAuthenticated() && (request.auth.uid == userId || isAdmin());
      allow write: if isAdmin();
    }
    
    // Apps collection - all authenticated users can read, only admins can write
    match /apps/{appId} {
      allow read: if isAuthenticated();
      allow write: if isAdmin();
    }
    
    // App secrets collection - only admins can access
    match /app_secrets/{secretId} {
      allow read, write: if isAdmin();
    }
  }
}
```

### 5. Storage Security Rules

Go to Storage → Rules and paste:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    
    // App icons - all authenticated users can read, only admins can write
    match /app_icons/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
                   firestore.get(/databases/(default)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    // APK files - all authenticated users can read, only admins can write
    match /apk_files/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
                   firestore.get(/databases/(default)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
  }
}
```

### 6. Create Initial Admin User

Since we need an admin to create other users, create the first admin manually:

1. Go to Firebase Console → Authentication
2. Click "Add user"
3. Enter email and password (e.g., `admin@gemcenter.com`)
4. Copy the User UID

5. Go to Firestore Database
6. Create a document in the `users` collection:
   - Document ID: [paste the User UID]
   - Fields:
     ```
     email: "admin@gemcenter.com"
     role: "admin"
     createdAt: [current timestamp]
     ```

### 7. Run the Application

**For Web:**
```bash
flutter run -d chrome
```

**For Android:**
```bash
flutter run -d android
```

**Build for Production:**

Web:
```bash
flutter build web
```

Android APK:
```bash
flutter build apk --release
```

Android App Bundle:
```bash
flutter build appbundle --release
```

## 📱 Platform-Specific Configuration

### Android Permissions

The app requires the following permissions (already configured in `AndroidManifest.xml`):
- Internet access
- Storage access (for APK downloads)
- Install packages (for APK installation)

### Web Deployment

To deploy the web version to Firebase Hosting:

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login to Firebase
firebase login

# Initialize Firebase Hosting
firebase init hosting

# Build and deploy
flutter build web
firebase deploy --only hosting
```

## 🔐 Security Considerations

### Production Recommendations

1. **User Creation via Cloud Function**:
   The current implementation creates users directly from the client, which logs out the admin. For production, implement a Cloud Function:

```javascript
// functions/index.js
const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

exports.createUser = functions.https.onCall(async (data, context) => {
  // Check if requester is admin
  if (!context.auth || !context.auth.token.admin) {
    throw new functions.https.HttpsError(
      'permission-denied',
      'Only admins can create users'
    );
  }

  const { email, password, role } = data;

  try {
    const userRecord = await admin.auth().createUser({
      email,
      password,
    });

    await admin.firestore().collection('users').doc(userRecord.uid).set({
      email,
      role,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true, uid: userRecord.uid };
  } catch (error) {
    throw new functions.https.HttpsError('internal', error.message);
  }
});
```

2. **Environment Variables**:
   - Never commit Firebase config to public repositories
   - Use environment variables for sensitive data

3. **Password Policy**:
   - Enforce strong passwords (current minimum: 6 characters)
   - Consider implementing password complexity requirements

4. **Rate Limiting**:
   - Implement rate limiting for login attempts
   - Use Firebase App Check to prevent abuse

## 📊 Data Model

### Collections

**users**
```
{
  uid: string (document ID)
  email: string
  role: "admin" | "user"
  createdAt: timestamp
}
```

**apps**
```
{
  id: string (auto-generated)
  name: string
  description: string
  iconUrl: string
  type: "WEB" | "MOBILE"
  webUrl: string (optional)
  apkUrl: string (optional)
  techStack: string
  customer: string
  createdAt: timestamp
}
```

**app_secrets**
```
{
  appId: string (matches apps document ID)
  adminUsername: string
  adminPassword: string
}
```

## 🎨 Customization

### Theming
The app uses Material 3 theming. To customize colors, edit `lib/main.dart`:

```dart
colorScheme: ColorScheme.fromSeed(
  seedColor: const Color(0xFF6366F1), // Change this color
  brightness: Brightness.light,
),
```

### Constants
All app-wide constants are in `lib/constants/app_constants.dart`:
- App name and version
- Grid layout settings
- Messages and labels
- Collection names

## 🐛 Troubleshooting

### Common Issues

1. **Firebase not initialized**:
   - Ensure `google-services.json` is in `android/app/`
   - Verify Firebase config in `main.dart`

2. **Permission denied errors**:
   - Check Firestore and Storage security rules
   - Verify user role in Firestore

3. **APK download fails**:
   - Check storage permissions on Android
   - Verify APK URL is accessible

4. **Build errors**:
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

## 📄 License

[Your License Here]

## 👥 Contributors

[Your Team/Name Here]

## 📞 Support

For issues and questions, please contact [your-email@example.com]
