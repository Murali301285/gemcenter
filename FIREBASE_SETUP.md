# Firebase Setup Guide for Gem Center

This guide will walk you through setting up Firebase for the Gem Center application.

## Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click **"Add Project"** or **"Create a project"**
3. Enter Project Name: **"Gem Center"** (or your preferred name)
4. Click **Continue**
5. (Optional) Enable Google Analytics if desired
6. Click **Create Project**
7. Wait for project creation to complete
8. Click **Continue** to go to your project dashboard

## Step 2: Enable Authentication

1. In the left sidebar, click **"Authentication"**
2. Click **"Get started"**
3. Click on the **"Sign-in method"** tab
4. Click on **"Email/Password"**
5. Toggle **"Enable"** to ON
6. Click **"Save"**

## Step 3: Create Firestore Database

1. In the left sidebar, click **"Firestore Database"**
2. Click **"Create database"**
3. Select **"Start in production mode"** (we'll add rules later)
4. Click **"Next"**
5. Choose a Cloud Firestore location (choose closest to your users)
6. Click **"Enable"**
7. Wait for database creation

### Add Security Rules

1. Click on the **"Rules"** tab
2. Replace the existing rules with:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isAdmin() {
      return isAuthenticated() && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    match /users/{userId} {
      allow read: if isAuthenticated() && (request.auth.uid == userId || isAdmin());
      allow write: if isAdmin();
    }
    
    match /apps/{appId} {
      allow read: if isAuthenticated();
      allow write: if isAdmin();
    }
    
    match /app_secrets/{secretId} {
      allow read, write: if isAdmin();
    }
  }
}
```

3. Click **"Publish"**

## Step 4: Create Storage

1. In the left sidebar, click **"Storage"**
2. Click **"Get started"**
3. Click **"Next"** (keep default security rules for now)
4. Choose a Cloud Storage location (same as Firestore)
5. Click **"Done"**

### Add Storage Security Rules

1. Click on the **"Rules"** tab
2. Replace the existing rules with:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    
    match /app_icons/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
                   firestore.get(/databases/(default)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    match /apk_files/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
                   firestore.get(/databases/(default)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
  }
}
```

3. Click **"Publish"**

## Step 5: Register Web App

1. In the project overview (click the home icon), click the **Web icon** (</>)
2. Enter App nickname: **"Gem Center Web"**
3. (Optional) Check **"Also set up Firebase Hosting"** if you want to deploy to Firebase
4. Click **"Register app"**
5. **Copy the Firebase configuration** - you'll need this!

It will look like this:
```javascript
const firebaseConfig = {
  apiKey: "AIza...",
  authDomain: "your-project.firebaseapp.com",
  projectId: "your-project",
  storageBucket: "your-project.appspot.com",
  messagingSenderId: "123456789",
  appId: "1:123456789:web:abc123"
};
```

6. Click **"Continue to console"**

### Update Flutter App with Web Config

Open `lib/main.dart` and replace the Firebase options:

```dart
await Firebase.initializeApp(
  options: const FirebaseOptions(
    apiKey: "YOUR_API_KEY",              // from firebaseConfig
    authDomain: "YOUR_AUTH_DOMAIN",      // from firebaseConfig
    projectId: "YOUR_PROJECT_ID",        // from firebaseConfig
    storageBucket: "YOUR_STORAGE_BUCKET", // from firebaseConfig
    messagingSenderId: "YOUR_MESSAGING_SENDER_ID", // from firebaseConfig
    appId: "YOUR_APP_ID",                // from firebaseConfig
  ),
);
```

## Step 6: Register Android App

1. In the project overview, click the **Android icon**
2. Enter Android package name: **`com.gemcenter.gem_center`**
3. (Optional) Enter app nickname: **"Gem Center Android"**
4. (Optional) Enter SHA-1 certificate (for advanced features)
5. Click **"Register app"**
6. **Download `google-services.json`**
7. Place the file in your Flutter project at: `android/app/google-services.json`
8. Click **"Next"** → **"Next"** → **"Continue to console"**

## Step 7: Create Initial Admin User

Since the app requires an admin to create other users, you need to create the first admin manually:

### A. Create User in Authentication

1. Go to **Authentication** → **Users** tab
2. Click **"Add user"**
3. Enter email: `admin@gemcenter.com` (or your preferred email)
4. Enter password: (choose a strong password)
5. Click **"Add user"**
6. **Copy the User UID** (you'll need this in the next step)

### B. Create User Document in Firestore

1. Go to **Firestore Database**
2. Click **"Start collection"**
3. Collection ID: `users`
4. Click **"Next"**
5. Document ID: **Paste the User UID you copied**
6. Add fields:
   - Field: `email`, Type: `string`, Value: `admin@gemcenter.com`
   - Field: `role`, Type: `string`, Value: `admin`
   - Field: `createdAt`, Type: `timestamp`, Value: (click "Set to current time")
7. Click **"Save"**

## Step 8: Test the Application

1. Run the Flutter app:
   ```bash
   flutter run -d chrome  # For web
   # OR
   flutter run -d android # For Android
   ```

2. Login with your admin credentials:
   - Email: `admin@gemcenter.com`
   - Password: (the password you set)

3. You should now be logged in as an admin!

## Step 9: (Optional) Set Up Firebase Hosting for Web

If you want to deploy the web version to Firebase Hosting:

1. Install Firebase CLI:
   ```bash
   npm install -g firebase-tools
   ```

2. Login to Firebase:
   ```bash
   firebase login
   ```

3. Initialize Firebase in your project:
   ```bash
   firebase init hosting
   ```
   - Select your Firebase project
   - Set public directory to: `build/web`
   - Configure as single-page app: `Yes`
   - Set up automatic builds with GitHub: (optional)

4. Build your Flutter web app:
   ```bash
   flutter build web
   ```

5. Deploy to Firebase:
   ```bash
   firebase deploy --only hosting
   ```

6. Your app will be live at: `https://your-project.web.app`

## Step 10: (Optional) Set Up Cloud Functions for User Creation

For production, you should create users via Cloud Functions to avoid logging out the admin:

1. Initialize Cloud Functions:
   ```bash
   firebase init functions
   ```
   - Choose JavaScript or TypeScript
   - Install dependencies

2. Edit `functions/index.js`:

```javascript
const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

exports.createUser = functions.https.onCall(async (data, context) => {
  // Verify admin
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const callerUid = context.auth.uid;
  const callerDoc = await admin.firestore().collection('users').doc(callerUid).get();
  
  if (!callerDoc.exists || callerDoc.data().role !== 'admin') {
    throw new functions.https.HttpsError('permission-denied', 'Only admins can create users');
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

3. Deploy functions:
   ```bash
   firebase deploy --only functions
   ```

4. Update your Flutter app to call this function instead of creating users directly.

## Troubleshooting

### Common Issues

**1. "Firebase not initialized" error**
- Make sure you've added the Firebase config to `main.dart`
- For Android, ensure `google-services.json` is in `android/app/`

**2. "Permission denied" errors**
- Check that security rules are published
- Verify the user's role in Firestore is set correctly

**3. Can't login**
- Verify the user exists in Authentication
- Verify the user document exists in Firestore with correct role

**4. Storage upload fails**
- Check Storage security rules
- Verify the user is authenticated and has admin role

## Next Steps

- Create additional users via the Admin panel
- Add your first application
- Test the smart launch functionality
- Deploy to production

## Support

If you encounter issues:
1. Check the [Firebase Console](https://console.firebase.google.com/) for errors
2. Review the security rules
3. Check the Flutter console for error messages
4. Refer to the main README.md for additional troubleshooting

---

**Congratulations!** Your Firebase backend is now set up and ready to use with Gem Center! 🎉
