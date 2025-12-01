# 🚀 Quick Start Guide - Gem Center

Get your Gem Center application up and running in minutes!

## ⚡ Prerequisites Check

Before you begin, ensure you have:
- ✅ Flutter SDK 3.9.2+ installed
- ✅ Firebase account created
- ✅ Android Studio or VS Code installed
- ✅ Chrome browser (for web testing)
- ✅ Android device/emulator (for mobile testing)

## 📦 Step 1: Install Dependencies

```bash
cd d:\Dev\GemCenterAG
flutter pub get
```

Expected output: "Got dependencies!"

## 🔥 Step 2: Set Up Firebase (15 minutes)

### A. Create Firebase Project
1. Go to https://console.firebase.google.com/
2. Click "Add Project" → Name it "Gem Center" → Create

### B. Enable Services
1. **Authentication**: Enable Email/Password
2. **Firestore**: Create database in production mode
3. **Storage**: Create storage in production mode

### C. Add Security Rules

**Firestore Rules** (copy from FIREBASE_SETUP.md or README.md)
**Storage Rules** (copy from FIREBASE_SETUP.md or README.md)

### D. Register Apps

**For Web:**
1. Add Web App → Copy config
2. Update `lib/main.dart` lines 14-22 with your config

**For Android:**
1. Add Android App → Package: `com.gemcenter.gem_center`
2. Download `google-services.json`
3. Place in `android/app/google-services.json`

### E. Create Admin User
1. Firebase Console → Authentication → Add User
2. Email: `admin@gemcenter.com`, Password: `admin123` (or your choice)
3. Copy the User UID
4. Firestore → Create collection `users` → Add document:
   - Document ID: [paste UID]
   - Fields:
     - `email`: "admin@gemcenter.com"
     - `role`: "admin"
     - `createdAt`: [current timestamp]

## 🏃 Step 3: Run the Application

### For Web (Recommended for first test):
```bash
flutter run -d chrome
```

### For Android:
```bash
flutter run -d android
```

## 🔐 Step 4: Login

Use your admin credentials:
- **Email**: admin@gemcenter.com
- **Password**: admin123 (or what you set)

## ✨ Step 5: Add Your First App

1. Click your profile icon → "Manage Apps"
2. Click the "+" button
3. Fill in the form:
   - **Name**: Test Web App
   - **Description**: My first test application
   - **Customer**: Test Company
   - **Type**: Web Application
   - **IP Address**: google.com
   - **Port**: (leave empty)
4. Click "Add App"

## 🎯 Step 6: Test Smart Launch

1. Go back to Dashboard
2. Click on your test app card
3. It should open Google in a new tab!

## 🎊 Congratulations!

You've successfully set up Gem Center! 

## 📋 Next Steps

### Add More Users
1. Profile → Manage Users → Add User
2. **Note**: This will log you out (see README for Cloud Function solution)

### Add Mobile App
1. Manage Apps → Add App
2. Select "Mobile Application"
3. Upload an APK file
4. Test on Android device

### Customize
- Edit `lib/constants/app_constants.dart` for app name, messages
- Edit `lib/main.dart` theme for colors
- Add your company logo

## 🐛 Troubleshooting

### "Firebase not initialized"
- Check `lib/main.dart` has correct Firebase config
- Ensure `google-services.json` is in `android/app/`

### "Permission denied" errors
- Verify Firestore security rules are published
- Check user has correct role in Firestore

### Can't login
- Verify user exists in Firebase Authentication
- Verify user document exists in Firestore `users` collection
- Check email/password are correct

### Build errors
```bash
flutter clean
flutter pub get
flutter run
```

## 📚 Documentation

- **Full Setup**: See `FIREBASE_SETUP.md`
- **Features**: See `README.md`
- **Architecture**: See `PROJECT_SUMMARY.md`

## 🎨 Screenshots & Demo

### Login Screen
Beautiful gradient background with Material 3 design

### Dashboard
Responsive grid layout with real-time app updates

### Admin Panel
Full CRUD operations with file upload support

## 🚀 Deployment

### Web Deployment
```bash
flutter build web
firebase deploy --only hosting
```

### Android APK
```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

### Android App Bundle (for Play Store)
```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

## 💡 Pro Tips

1. **Test on Web First**: Faster development cycle
2. **Use Chrome DevTools**: Debug responsive layouts
3. **Check Firebase Console**: Monitor usage and errors
4. **Enable Analytics**: Track app usage
5. **Backup Firestore**: Export your data regularly

## 🔒 Security Checklist

- [ ] Changed default admin password
- [ ] Published Firestore security rules
- [ ] Published Storage security rules
- [ ] Removed Firebase config from public repos
- [ ] Enabled App Check (optional but recommended)
- [ ] Set up Cloud Functions for user creation (production)

## 📞 Need Help?

- Check `README.md` for detailed documentation
- Review `FIREBASE_SETUP.md` for Firebase configuration
- See `PROJECT_SUMMARY.md` for architecture details

---

**Built with ❤️ using Flutter & Firebase**

Version 1.0.0 | Last Updated: November 2025
