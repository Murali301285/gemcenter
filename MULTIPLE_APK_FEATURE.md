# 🚀 Multiple APK Upload Feature - Implementation Guide

**Date**: November 25, 2025 - 3:25 PM IST  
**Feature**: Multiple APK uploads with remarks and remove functionality  
**Status**: 🔄 **IN PROGRESS**

---

## 🎯 **Requirements**

1. ✅ **Multiple APKs**: Support uploading multiple APK files per app
2. ✅ **Remarks**: Add optional remarks when uploading APK
3. ✅ **Remove APK**: Delete uploaded APKs with confirmation
4. ✅ **List Display**: Show all uploaded APKs with details

---

## 📊 **Data Model Changes**

### **New Model: `AppApk`**

```dart
class AppApk {
  final String id;
  final String fileName;
  final String fileUrl;
  final int fileSizeBytes;
  final String remarks;        // Optional remarks
  final String version;        // Optional version
  final DateTime uploadedAt;
  final String uploadedBy;
}
```

### **Updated `AppModel`:**

```dart
class AppModel {
  // ... other fields
  final String? apkUrl;  // Deprecated - kept for backward compatibility
  final List<AppApk> apks;  // NEW: Multiple APK files
}
```

---

## 🔧 **Implementation Steps**

### **Step 1: Update Data Model** ✅ DONE

- [x] Created `AppApk` class in `app_model.dart`
- [x] Added `apks` list to `AppModel`
- [x] Updated Firestore serialization
- [x] Kept `apkUrl` for backward compatibility

### **Step 2: Update Screen State** ✅ DONE

- [x] Replaced `File? _apkFile` with `List<AppApk> _apks`
- [x] Removed `_webApkFile` and `_existingApkUrl`
- [x] Updated `initState` to load existing APKs

### **Step 3: Implement Upload with Remarks** 🔄 IN PROGRESS

Need to update `_pickApk()` method to:
1. Show file picker
2. Show remarks dialog (optional)
3. Upload to Firebase Storage
4. Add to `_apks` list

### **Step 4: Implement Remove Functionality** 🔄 TODO

Need to create `_removeApk()` method to:
1. Show confirmation dialog
2. Delete from Firebase Storage
3. Remove from `_apks` list

### **Step 5: Update UI** 🔄 TODO

Need to update the Mobile App section to:
1. Show list of uploaded APKs
2. Display file name, size, remarks, date
3. Add "Remove" button for each APK
4. Add "Upload APK" button

---

## 💻 **Key Code Changes**

### **Upload APK with Remarks:**

```dart
Future<void> _uploadApk() async {
  try {
    // 1. Pick file
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: kIsWeb,
    );
    
    if (result == null) return;
    
    // 2. Validate APK extension
    final fileName = result.files.single.name;
    if (!fileName.toLowerCase().endsWith('.apk')) {
      // Show error
      return;
    }
    
    // 3. Show remarks dialog
    final remarks = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Upload APK'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('File: $fileName'),
            SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                labelText: 'Remarks (Optional)',
                hintText: 'e.g., Version 1.0.2, Bug fixes',
              ),
              maxLines: 3,
              onChanged: (value) => remarksText = value,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, remarksText),
            child: Text('Upload'),
          ),
        ],
      ),
    );
    
    if (remarks == null) return; // User cancelled
    
    // 4. Upload to Firebase Storage
    final storageRef = FirebaseStorage.instance
        .ref()
        .child('apk_files')
        .child('${DateTime.now().millisecondsSinceEpoch}_$fileName');
    
    UploadTask uploadTask;
    if (kIsWeb) {
      uploadTask = storageRef.putData(result.files.single.bytes!);
    } else {
      uploadTask = storageRef.putFile(File(result.files.single.path!));
    }
    
    final snapshot = await uploadTask;
    final downloadUrl = await snapshot.ref.getDownloadURL();
    
    // 5. Create AppApk object
    final apk = AppApk(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fileName: fileName,
      fileUrl: downloadUrl,
      fileSizeBytes: result.files.single.size,
      remarks: remarks,
      version: '', // Can add version input later
      uploadedAt: DateTime.now(),
      uploadedBy: currentUser.email ?? 'Unknown',
    );
    
    // 6. Add to list
    setState(() {
      _apks.add(apk);
    });
    
    // 7. Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('APK uploaded successfully')),
    );
    
  } catch (e) {
    // Show error
  }
}
```

### **Remove APK with Confirmation:**

```dart
Future<void> _removeApk(AppApk apk) async {
  // 1. Show confirmation dialog
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Remove APK'),
      content: Text('Are you sure you want to remove "${apk.fileName}"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red,
          ),
          child: Text('Remove'),
        ),
      ],
    ),
  );
  
  if (confirmed != true) return;
  
  try {
    // 2. Delete from Firebase Storage
    final storageRef = FirebaseStorage.instance.refFromURL(apk.fileUrl);
    await storageRef.delete();
    
    // 3. Remove from list
    setState(() {
      _apks.removeWhere((a) => a.id == apk.id);
    });
    
    // 4. Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('APK removed successfully')),
    );
    
  } catch (e) {
    // Show error
  }
}
```

### **UI - APK List Display:**

```dart
// Mobile App Fields
if (_selectedTypes.contains(AppConstants.appTypeMobile)) ...[
  const SizedBox(height: 16),
  Text(
    'APK Files (${_apks.length})',
    style: Theme.of(context).textTheme.titleMedium,
  ),
  const SizedBox(height: 8),
  
  // List of uploaded APKs
  if (_apks.isNotEmpty)
    ...apks.map((apk) => Card(
      child: ListTile(
        leading: Icon(Icons.android, color: Colors.green),
        title: Text(apk.fileName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Size: ${(apk.fileSizeBytes / 1024 / 1024).toStringAsFixed(2)} MB'),
            if (apk.remarks.isNotEmpty)
              Text('Remarks: ${apk.remarks}'),
            Text('Uploaded: ${DateFormat('MMM dd, yyyy').format(apk.uploadedAt)}'),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.download),
              onPressed: () => launchUrl(Uri.parse(apk.fileUrl)),
              tooltip: 'Download',
            ),
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red),
              onPressed: () => _removeApk(apk),
              tooltip: 'Remove',
            ),
          ],
        ),
      ),
    )).toList(),
  
  // Upload button
  const SizedBox(height: 8),
  FilledButton.icon(
    onPressed: _uploadApk,
    icon: Icon(Icons.upload_file),
    label: Text('Upload APK'),
  ),
],
```

---

## 🧪 **Testing Checklist**

### **Upload APK:**
- [ ] Click "Upload APK" button
- [ ] File picker opens
- [ ] Select APK file
- [ ] Remarks dialog appears
- [ ] Enter remarks (optional)
- [ ] Click "Upload"
- [ ] Upload progress shows
- [ ] APK appears in list
- [ ] File is saved to Firebase Storage

### **Remove APK:**
- [ ] Click delete icon on APK
- [ ] Confirmation dialog appears
- [ ] Click "Remove"
- [ ] APK is removed from list
- [ ] File is deleted from Firebase Storage
- [ ] Success message shows

### **Multiple APKs:**
- [ ] Upload multiple APKs
- [ ] All APKs show in list
- [ ] Each has unique ID
- [ ] Can remove individual APKs
- [ ] Can download each APK

---

## 📝 **Next Steps**

1. ✅ Complete `_uploadApk()` method implementation
2. ✅ Complete `_removeApk()` method implementation
3. ✅ Update UI to show APK list
4. ✅ Update `_saveApp()` to save apks list
5. ✅ Test upload functionality
6. ✅ Test remove functionality
7. ✅ Test with multiple APKs

---

**Status**: Model changes complete, implementing upload/remove methods next! 🚀
