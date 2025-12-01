# 🔥 Firebase Storage Setup Guide

**Date**: November 24, 2025 - 3:22 PM IST  
**Purpose**: Enable Firebase Storage for document uploads  
**Status**: 📋 **SETUP REQUIRED**

---

## 🎯 **What is Firebase Storage?**

Firebase Storage is used in your Gem Center app for:
- ✅ **Document uploads** (PDF, Word, Images)
- ✅ **App icons** storage
- ✅ **APK files** storage
- ✅ **User profile pictures** (if needed)

---

## 📋 **Prerequisites**

Before enabling Storage, ensure you have:
- ✅ Firebase project created
- ✅ Firebase Console access
- ✅ Admin/Owner permissions on the project

---

## 🚀 **Step-by-Step Setup**

### **Step 1: Go to Firebase Console**

1. Open your browser
2. Go to: **https://console.firebase.google.com/**
3. Select your **Gem Center** project

---

### **Step 2: Enable Firebase Storage**

1. In the left sidebar, click **"Build"**
2. Click **"Storage"**
3. Click **"Get Started"** button
4. You'll see a dialog about security rules

---

### **Step 3: Choose Security Rules Mode**

You have two options:

#### **Option A: Start in Test Mode** (Recommended for Development)
```
// Test mode - Anyone can read/write (TEMPORARY!)
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /{allPaths=**} {
      allow read, write: if request.time < timestamp.date(2025, 12, 31);
    }
  }
}
```
- ✅ Quick setup
- ✅ Good for testing
- ⚠️ **NOT secure for production**
- ⚠️ Expires on Dec 31, 2025

#### **Option B: Start in Production Mode** (Recommended)
```
// Production mode - Only authenticated users
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /{allPaths=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```
- ✅ Secure
- ✅ Only authenticated users can upload
- ✅ Good for production

**Choose Option B for better security!**

---

### **Step 4: Click "Next" and "Done"**

1. Click **"Next"** after choosing rules
2. Select your **Cloud Storage location** (choose closest to your users)
   - Example: `asia-south1` (Mumbai, India)
   - Example: `us-central1` (Iowa, USA)
3. Click **"Done"**

Firebase will create your Storage bucket!

---

### **Step 5: Configure Security Rules (Production)**

After setup, update your security rules for better control:

1. In Firebase Console, go to **Storage**
2. Click **"Rules"** tab
3. Replace with these **production-ready rules**:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    
    // App icons - Anyone can read, only authenticated users can write
    match /app_icons/{fileName} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    
    // APK files - Anyone can read, only authenticated users can write
    match /apk_files/{fileName} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    
    // App documents - Only authenticated users can read/write
    match /app_documents/{fileName} {
      allow read: if request.auth != null;
      allow write: if request.auth != null 
                   && request.resource.size < 10 * 1024 * 1024  // Max 10MB
                   && request.resource.contentType.matches('application/pdf|application/msword|application/vnd.*|image/.*');
    }
    
    // User profile pictures (if needed)
    match /user_profiles/{userId}/{fileName} {
      allow read: if true;
      allow write: if request.auth != null 
                   && request.auth.uid == userId
                   && request.resource.size < 5 * 1024 * 1024  // Max 5MB
                   && request.resource.contentType.matches('image/.*');
    }
  }
}
```

4. Click **"Publish"**

---

## ✅ **Verify Setup**

### **Check if Storage is Enabled:**

1. Go to Firebase Console → Storage
2. You should see:
   - ✅ Storage bucket URL (e.g., `gs://your-project.appspot.com`)
   - ✅ Files section (empty initially)
   - ✅ Rules tab
   - ✅ Usage tab

---

## 🧪 **Test Storage in Your App**

### **Test Document Upload:**

1. **Run your app**: http://localhost:8080
2. **Login** as admin
3. **Go to** Profile → Manage Apps
4. **Edit an app** or create new one
5. **Scroll to** "Documents" section
6. **Click** "Upload Document"
7. **Select** a PDF/Word/Image file
8. **Upload** and check if it works!

### **Expected Behavior:**
- ✅ File picker opens
- ✅ Upload progress shows
- ✅ File appears in list
- ✅ File is stored in Firebase Storage
- ✅ Download URL is saved in Firestore

### **If Upload Fails:**
- ❌ Check Firebase Console → Storage → Rules
- ❌ Check browser console for errors (F12)
- ❌ Verify user is authenticated
- ❌ Check file size (max 10MB)
- ❌ Check file type (PDF, Word, Images only)

---

## 📊 **Storage Limits**

### **Free Tier (Spark Plan):**
- **Storage**: 5 GB
- **Downloads**: 1 GB/day
- **Uploads**: 20,000/day

### **Paid Tier (Blaze Plan):**
- **Storage**: $0.026/GB/month
- **Downloads**: $0.12/GB
- **Uploads**: Free

**For most apps, free tier is sufficient!**

---

## 🔒 **Security Best Practices**

### **1. File Size Limits**
```javascript
// In security rules
request.resource.size < 10 * 1024 * 1024  // 10MB max
```

### **2. File Type Validation**
```javascript
// Only allow specific file types
request.resource.contentType.matches('application/pdf|image/.*')
```

### **3. Authentication Required**
```javascript
// Only authenticated users
allow write: if request.auth != null;
```

### **4. User-Specific Access**
```javascript
// Users can only access their own files
allow write: if request.auth.uid == userId;
```

---

## 🛠️ **Troubleshooting**

### **Problem: "Permission Denied" Error**

**Solution:**
1. Check if user is logged in
2. Verify security rules allow the operation
3. Check if file path matches rules

### **Problem: "Storage bucket not configured"**

**Solution:**
1. Go to Firebase Console → Storage
2. Click "Get Started" if not enabled
3. Wait a few minutes for setup to complete

### **Problem: "File too large"**

**Solution:**
1. Check file size (max 10MB in your app)
2. Compress file if needed
3. Update size limit in security rules if needed

### **Problem: "Invalid file type"**

**Solution:**
1. Check allowed file types in code
2. Update security rules to allow the file type
3. Verify file extension is correct

---

## 📝 **Quick Reference**

### **Firebase Console URLs:**
- **Main Console**: https://console.firebase.google.com/
- **Storage**: https://console.firebase.google.com/project/YOUR_PROJECT/storage
- **Rules**: https://console.firebase.google.com/project/YOUR_PROJECT/storage/rules

### **Your App Code:**
- **Upload Logic**: `lib/screens/admin/add_edit_app_screen.dart` (line ~270)
- **Storage Import**: `import 'package:firebase_storage/firebase_storage.dart';`
- **Upload Method**: `_uploadDocument()`

---

## 🎯 **Summary**

### **To Enable Firebase Storage:**

1. ✅ Go to Firebase Console
2. ✅ Navigate to Storage
3. ✅ Click "Get Started"
4. ✅ Choose security rules (Production mode recommended)
5. ✅ Select storage location
6. ✅ Click "Done"
7. ✅ Update security rules (optional but recommended)
8. ✅ Test upload in your app

### **Time Required:**
- **Setup**: 2-3 minutes
- **Testing**: 1-2 minutes
- **Total**: ~5 minutes

---

## 🎊 **Next Steps**

After enabling Storage:

1. ✅ Test document upload in your app
2. ✅ Verify files appear in Firebase Console
3. ✅ Test download functionality
4. ✅ Monitor storage usage
5. ✅ Set up billing alerts (if using paid tier)

---

## 📞 **Need Help?**

If you encounter issues:

1. **Check Firebase Status**: https://status.firebase.google.com/
2. **Firebase Docs**: https://firebase.google.com/docs/storage
3. **Check Console Errors**: Press F12 in browser
4. **Review Security Rules**: Firebase Console → Storage → Rules

---

**Storage Setup Guide Complete!** 🔥

Follow these steps to enable Firebase Storage and start uploading documents in your Gem Center app! 🚀
