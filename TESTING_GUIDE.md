# 🧪 Testing Guide - Gem Center

Complete guide to test all features of the Gem Center application.

## 📋 Table of Contents
1. [Setup for Testing](#setup-for-testing)
2. [Screen-by-Screen Testing](#screen-by-screen-testing)
3. [Feature Testing](#feature-testing)
4. [Smart Launch Testing](#smart-launch-testing)
5. [Test Scenarios](#test-scenarios)

---

## 🚀 Setup for Testing

### Option 1: Quick Test Without Firebase (UI Only)

You can view the UI without Firebase by temporarily commenting out Firebase initialization:

```dart
// lib/main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // COMMENT OUT FOR UI TESTING:
  // await Firebase.initializeApp(...);

  runApp(const MyApp());
}
```

Then run:
```bash
flutter run -d chrome
```

**Note**: This will show errors when trying to login, but you can see the UI.

### Option 2: Full Testing With Firebase (Recommended)

Follow the **QUICK_START.md** guide to set up Firebase, then:

```bash
# For Web
flutter run -d chrome

# For Android
flutter run
```

---

## 📱 Screen-by-Screen Testing

### 1. Login Screen ✅

**What to See:**
- Gradient background (indigo to purple)
- Centered white card with rounded corners
- Diamond icon at top
- "Gem Center" title
- "Enterprise Application Portal" subtitle
- Email input field
- Password input field with show/hide toggle
- Login button
- Version number at bottom

**Test Cases:**
```
✓ Empty email → Shows "Please enter your email"
✓ Invalid email (no @) → Shows "Please enter a valid email"
✓ Empty password → Shows "Please enter your password"
✓ Short password (<6 chars) → Shows "Password must be at least 6 characters"
✓ Wrong credentials → Shows error snackbar
✓ Correct credentials → Navigates to Dashboard
✓ Loading state → Shows spinner on button
```

**Test Data:**
```
Email: admin@gemcenter.com
Password: admin123 (or what you set)
```

---

### 2. Dashboard / Home Screen ✅

**What to See:**
- App bar with "Gem Center" title and diamond icon
- Profile avatar on right (shows first letter of email)
- Search bar with rounded corners
- Grid of application cards (2 columns on mobile, 4 on web)
- Each card shows:
  - App icon/placeholder
  - App name
  - Short description
  - Type badge (WEB in blue, MOBILE in green)

**Test Cases:**
```
✓ Empty state → Shows "No applications available"
✓ Search functionality → Filters apps by name
✓ Clear search → Shows all apps again
✓ Click app card → Launches app (Smart Launch)
✓ Long press card → Shows app details bottom sheet
✓ Real-time update → New apps appear instantly
✓ Profile menu → Shows user info and options
```

**Profile Menu Options:**
```
For Admin:
- Manage Apps
- Manage Users
- Change Password
- Logout

For User:
- Change Password
- Logout
```

---

### 3. App Details Bottom Sheet ✅

**What to See:**
- Drag handle at top
- App icon and name
- Type badge (WEB/MOBILE)
- Description section with icon
- Customer section with icon
- Tech Stack section with icon
- Web URL or APK info
- **Admin Only**: Red-bordered Admin Credentials section
- Launch App button

**Test Cases:**
```
✓ Shows all app information
✓ Admin sees credentials section
✓ User does NOT see credentials section
✓ Password reveal/hide toggle works
✓ Launch button triggers Smart Launch
✓ Swipe down to dismiss
```

---

### 4. Admin: Manage Apps Screen ✅

**What to See:**
- "Manage Apps" title in app bar
- List of all applications
- Each item shows:
  - App icon
  - Name and description
  - Type badge and customer
  - Edit button (blue pencil)
  - Delete button (red trash)
- Floating "+" button at bottom right

**Test Cases:**
```
✓ Empty state → Shows "No applications yet"
✓ Click + button → Opens Add App form
✓ Click Edit → Opens Edit App form with pre-filled data
✓ Click Delete → Shows confirmation dialog
✓ Confirm delete → App removed from list
✓ Cancel delete → Nothing happens
```

---

### 5. Admin: Add/Edit App Form ✅

**What to See:**
- "Add New App" or "Edit App" title
- Scrollable form with sections:
  1. **General Information**
     - App Name (required)
     - Description (required)
     - Customer (required)
     - Tech Stack (optional)
  
  2. **App Type**
     - Dropdown: Web/Mobile
     - **If Web**: IP Address, Port fields
     - **If Mobile**: APK file picker with upload button
  
  3. **App Icon**
     - Image preview
     - Select Icon button
  
  4. **Admin Credentials** (red section)
     - Admin Username
     - Admin Password
  
  5. **Save Button**
     - Shows loading spinner during upload

**Test Cases:**

**Validation:**
```
✓ Empty name → Error message
✓ Empty description → Error message
✓ Empty customer → Error message
✓ Web app without IP → Error snackbar
✓ New mobile app without APK → Error snackbar
```

**Web App Creation:**
```
1. Fill in name: "Test Web App"
2. Fill in description: "Testing web application"
3. Fill in customer: "Test Company"
4. Select type: Web Application
5. Enter IP: google.com
6. Enter port: (leave empty or 443)
7. Click Select Icon → Choose image
8. Enter admin username: admin
9. Enter admin password: password123
10. Click "Add App"
✓ Success message appears
✓ Navigates back to Manage Apps
✓ New app appears in list
```

**Mobile App Creation:**
```
1. Fill in name: "Test Mobile App"
2. Fill in description: "Testing mobile application"
3. Fill in customer: "Test Company"
4. Select type: Mobile Application
5. Click "Select APK" → Choose .apk file
✓ Shows "APK Selected: filename.apk"
✓ Upload progress bar appears during save
6. Click Select Icon → Choose image
7. Click "Add App"
✓ Success message appears
✓ App appears in list
```

**Edit App:**
```
1. Open existing app for editing
✓ All fields pre-filled with existing data
✓ Can change any field
✓ Can upload new icon/APK
✓ Existing files shown if not changing
2. Make changes
3. Click "Update App"
✓ Success message
✓ Changes reflected immediately
```

---

### 6. Admin: Manage Users Screen ✅

**What to See:**
- "Manage Users" title
- List of all users
- Each user card shows:
  - Circular avatar (purple for admin, blue for user)
  - Email address
  - Role badge (ADMIN/USER)
  - Creation date
  - "You" chip for current user
- Floating "+" button

**Test Cases:**
```
✓ Shows all users from Firestore
✓ Admin users have purple avatar
✓ Regular users have blue avatar
✓ Current user marked with "You" chip
✓ Click + button → Opens Create User dialog
```

**Create User Dialog:**
```
Fields:
- Email (required, must be valid)
- Password (required, min 6 chars)
- Role dropdown (User/Admin)

Test Cases:
✓ Empty email → Validation error
✓ Invalid email → Validation error
✓ Empty password → Validation error
✓ Short password → Validation error
✓ Valid data → User created
✓ Shows warning about re-login (current limitation)
```

---

## 🎯 Feature Testing

### 1. Authentication Flow

```
Test: Login → Logout → Login Again

Steps:
1. Open app → Should show Login screen
2. Enter credentials → Click Login
✓ Shows loading spinner
✓ On success: Navigates to Dashboard
✓ On error: Shows error message

3. Click profile icon → Click Logout
✓ Returns to Login screen
✓ Session cleared

4. Login again
✓ Works correctly
```

### 2. Change Password

```
Steps:
1. Login as any user
2. Click profile icon → Change Password
3. Enter current password
4. Enter new password
5. Confirm new password
✓ Passwords must match
✓ Success message shown
6. Logout and login with new password
✓ New password works
```

### 3. Search Functionality

```
Steps:
1. Go to Dashboard
2. Type in search bar
✓ Results filter in real-time
✓ Searches app name, description, customer
3. Clear search
✓ All apps shown again
```

### 4. Real-time Synchronization

```
Test: Multi-device sync

Steps:
1. Open app on Device A (logged in as Admin)
2. Open app on Device B (logged in as User)
3. On Device A: Add new app
✓ Device B sees new app instantly (no refresh needed)
4. On Device A: Edit app
✓ Device B sees changes instantly
5. On Device A: Delete app
✓ Device B sees app removed instantly
```

---

## 🚀 Smart Launch Testing

### Test Matrix

| User Platform | App Type | Expected Behavior |
|--------------|----------|-------------------|
| Web Browser | Web App | ✅ Opens URL in new tab |
| Web Browser | Mobile App | ✅ Shows blocking dialog |
| Android Mobile | Web App | ✅ Opens in system browser |
| Android Mobile | Mobile App | ✅ Downloads APK & prompts install |

### Detailed Test Cases

#### Test 1: Web Browser + Web App ✅
```
Setup:
1. Run app in Chrome: flutter run -d chrome
2. Login
3. Create web app with URL: google.com

Test:
1. Click app card on dashboard
✓ New tab opens with google.com
✓ Success snackbar shown
```

#### Test 2: Web Browser + Mobile App ✅
```
Setup:
1. Run app in Chrome
2. Create mobile app with APK

Test:
1. Click mobile app card
✓ Dialog appears: "Please open Gem Center on your mobile to download this app"
✓ No download happens
```

#### Test 3: Android Mobile + Web App ✅
```
Setup:
1. Run app on Android: flutter run
2. Login
3. Create web app with URL: google.com

Test:
1. Click web app card
✓ System browser opens
✓ Navigates to google.com
✓ Success snackbar shown
```

#### Test 4: Android Mobile + Mobile App ✅
```
Setup:
1. Run app on Android
2. Create mobile app with valid APK

Test:
1. Click mobile app card
✓ Permission dialog appears (if first time)
✓ Download starts
✓ Progress shown (in service, not UI currently)
✓ APK saved to device
✓ Install prompt appears
✓ User can install app
```

---

## 📝 Test Scenarios

### Scenario 1: New Admin Setup
```
1. Fresh Firebase setup
2. Create admin user manually in Firebase
3. Login to app
✓ Dashboard shows empty state
4. Click profile → Manage Apps
✓ Shows empty state
5. Add first app
✓ Success
6. Return to dashboard
✓ App appears
7. Click profile → Manage Users
✓ Shows only admin user
8. Create new user
✓ Success (with re-login warning)
```

### Scenario 2: Regular User Experience
```
1. Login as regular user (not admin)
2. View dashboard
✓ Can see all apps
✓ Can search apps
✓ Can launch apps
3. Click profile icon
✓ Does NOT see "Manage Apps"
✓ Does NOT see "Manage Users"
✓ Can only change password and logout
4. Long press app card
✓ Details shown
✓ Does NOT see admin credentials
```

### Scenario 3: Admin Full Workflow
```
1. Login as admin
2. Add 3 web apps
3. Add 2 mobile apps
4. Test search with each app name
5. Edit one app
6. Delete one app
7. Create 2 new users (1 admin, 1 user)
8. Logout
9. Login as new user
10. Verify user can see apps but not manage
```

### Scenario 4: Error Handling
```
Test network errors:
1. Disconnect internet
2. Try to login
✓ Shows network error
3. Reconnect
4. Login
✓ Works

Test validation:
1. Try to add app with empty fields
✓ Shows validation errors
2. Try to add web app without IP
✓ Shows error snackbar
```

---

## 🐛 Known Limitations to Test

### 1. User Creation Logs Out Admin
```
Expected Behavior:
- Admin creates user
- Admin gets logged out
- Must login again

Why: Firebase Auth limitation (client-side)
Solution: Use Cloud Function (see README)
```

### 2. Web File Upload
```
Expected Behavior:
- File picker works on mobile
- Web shows "additional handling" message

Why: Web file handling is different
Solution: Implement web-specific upload (future)
```

### 3. APK Installation
```
Expected Behavior:
- APK downloads
- User must manually approve installation

Why: Android security feature
Cannot be automated
```

---

## ✅ Testing Checklist

### Basic Functionality
- [ ] App launches without errors
- [ ] Login screen appears
- [ ] Can login with valid credentials
- [ ] Invalid credentials show error
- [ ] Dashboard loads
- [ ] Apps display in grid
- [ ] Search works
- [ ] Profile menu opens

### Admin Features
- [ ] Can access Manage Apps
- [ ] Can add web app
- [ ] Can add mobile app
- [ ] Can edit app
- [ ] Can delete app
- [ ] Can access Manage Users
- [ ] Can create user
- [ ] File uploads work

### User Features
- [ ] Cannot access admin screens
- [ ] Can view apps
- [ ] Can search apps
- [ ] Can launch apps
- [ ] Cannot see admin credentials
- [ ] Can change password

### Smart Launch
- [ ] Web + Web → New tab
- [ ] Web + Mobile → Blocked
- [ ] Mobile + Web → Browser
- [ ] Mobile + Mobile → Download

### UI/UX
- [ ] Responsive on different screen sizes
- [ ] Loading states show
- [ ] Error messages clear
- [ ] Success messages show
- [ ] Animations smooth
- [ ] Icons display correctly

---

## 📊 Performance Testing

### Load Testing
```
1. Add 50+ apps
✓ Dashboard loads quickly
✓ Search remains fast
✓ Scrolling smooth

2. Upload large APK (100MB+)
✓ Progress shown
✓ Upload completes
✓ No UI freeze
```

### Real-time Testing
```
1. Open on 5 devices
2. Make changes on one
✓ All devices update within 1-2 seconds
```

---

## 🎥 Recording Test Results

### Screenshots to Capture
1. Login screen
2. Dashboard with apps
3. App details (user view)
4. App details (admin view with credentials)
5. Manage apps screen
6. Add app form
7. Manage users screen
8. Profile menu
9. Search results
10. Smart launch in action

### Videos to Record
1. Complete login to dashboard flow
2. Adding a new app (full process)
3. Smart launch demonstration
4. Real-time sync between devices
5. Admin workflow (add/edit/delete)

---

## 📞 Reporting Issues

If you find bugs during testing:

1. **Note the steps to reproduce**
2. **Capture screenshot/video**
3. **Check browser/device console for errors**
4. **Note your environment**:
   - Flutter version
   - Platform (Web/Android)
   - Browser (if web)
   - Android version (if mobile)

---

## 🎉 Success Criteria

Your testing is successful when:

✅ All screens load correctly
✅ All forms validate properly
✅ Smart Launch works on all platforms
✅ Admin can manage apps and users
✅ Users have restricted access
✅ Real-time sync works
✅ No crashes or errors
✅ UI is responsive and smooth

---

**Happy Testing! 🚀**

For issues or questions, refer to README.md or FIREBASE_SETUP.md
