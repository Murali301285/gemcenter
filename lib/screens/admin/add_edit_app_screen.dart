import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/app_model.dart';
import '../../models/app_secret_model.dart';
import '../../models/user_model.dart';
import '../../models/project_bucket_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/project_bucket_provider.dart';
import '../../constants/app_constants.dart';
import '../../widgets/progress_dialog.dart';

class AddEditAppScreen extends StatefulWidget {
  final AppModel? app; // null for add, non-null for edit

  const AddEditAppScreen({super.key, this.app});

  @override
  State<AddEditAppScreen> createState() => _AddEditAppScreenState();
}

class _AddEditAppScreenState extends State<AddEditAppScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _customerController;
  late TextEditingController _techStackController;
  late TextEditingController _adminUsernameController;
  late TextEditingController _adminPasswordController;
  late TextEditingController _ipAddressController;
  late TextEditingController _portController;
  late TextEditingController _gitRepoController;

  // State - Multi-select types
  Set<String> _selectedTypes = {AppConstants.appTypeWeb};
  File? _iconFile;
  PlatformFile? _webIconFile;  // For web icon uploads
  List<AppApk> _apks = []; // Multiple APK files
  String? _existingIconUrl;
  
  // New Phase 2 fields
  DateTime _createdDate = DateTime.now();
  DateTime? _deployedDate;
  String? _selectedOwnerId;
  bool _showAdminPassword = false;
  List<UserModel> _availableUsers = []; // Store users list
  bool _loadingUsers = true;
  List<String> _teamMembers = []; // Team member names
  List<AppUpdate> _updates = []; // Updates/Activity log
  List<AppDocument> _documents = []; // Uploaded documents

  // Project Bucket fields
  String? _selectedBucketId;
  String? _selectedBucketName;
  List<ProjectBucketModel> _availableBuckets = [];
  bool _loadingBuckets = true;

  bool get isEditMode => widget.app != null;

  @override
  void initState() {
    super.initState();
    
    // Initialize controllers
    _nameController = TextEditingController(text: widget.app?.name ?? '');
    _descriptionController = TextEditingController(text: widget.app?.description ?? '');
    _customerController = TextEditingController(text: widget.app?.customer ?? '');
    _techStackController = TextEditingController(text: widget.app?.techStack ?? '');
    _adminUsernameController = TextEditingController();
    _adminPasswordController = TextEditingController();
    _ipAddressController = TextEditingController();
    _portController = TextEditingController();
    _gitRepoController = TextEditingController(text: widget.app?.gitRepoUrl ?? '');


    if (widget.app != null) {
      _selectedTypes = widget.app!.types.toSet();
      _existingIconUrl = widget.app!.iconUrl;
      _apks = List<AppApk>.from(widget.app!.apks);
      _createdDate = widget.app!.createdAt;
      _deployedDate = widget.app!.deployedOn;
      _selectedOwnerId = widget.app!.ownerId;
      _teamMembers = List<String>.from(widget.app!.teamMembers);
      _updates = List<AppUpdate>.from(widget.app!.updates);
      _documents = List<AppDocument>.from(widget.app!.documents);
      
      // Load bucket data
      _selectedBucketId = widget.app!.bucketId;
      _selectedBucketName = widget.app!.bucketName;

      // Parse web URL if exists
      if (widget.app!.webUrl != null) {
        final parts = widget.app!.webUrl!.split(':');
        if (parts.length == 2) {
          _ipAddressController.text = parts[0];
          _portController.text = parts[1];
        } else {
          _ipAddressController.text = widget.app!.webUrl!;
        }
      }

      // Load existing secrets if editing
      _loadExistingSecrets();
    }

    // Load users and buckets for dropdowns
    _loadUsers();
    _loadBuckets();
  }

  Future<void> _loadUsers() async {
    try {
      final users = await context.read<AuthProvider>().getAllActiveUsers();
      final currentUser = context.read<AuthProvider>().currentUser;
      
      if (mounted) {
        setState(() {
          _availableUsers = users;
          _loadingUsers = false;
          
          // Set default owner to current user if not set
          if (_selectedOwnerId == null && currentUser != null) {
            _selectedOwnerId = currentUser.uid;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingUsers = false;
        });
      }
    }
  }

  Future<void> _loadBuckets() async {
    try {
      final buckets = context.read<ProjectBucketProvider>().buckets;
      
      if (mounted) {
        setState(() {
          _availableBuckets = buckets;
          _loadingBuckets = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingBuckets = false;
        });
      }
    }
  }

  Future<void> _loadExistingSecrets() async {
    if (widget.app != null) {
      final secret = await context.read<AppProvider>().getAppSecret(widget.app!.id);
      if (secret != null && mounted) {
        setState(() {
          _adminUsernameController.text = secret.adminUsername;
          _adminPasswordController.text = secret.adminPassword;
        });
      }
    }
  }

  Future<void> _pickIcon() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: kIsWeb,  // Need data for web uploads
      );

      if (result != null && result.files.single != null) {
        setState(() {
          if (kIsWeb) {
            // For web, we'll use the bytes directly during upload
            _iconFile = null;
            _webIconFile = result.files.single;
          } else {
            _iconFile = File(result.files.single.path!);
            _webIconFile = null;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking icon: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _uploadApk() async {
    try {
      // 1. Pick file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: kIsWeb,
        allowedExtensions: kIsWeb ? null : ['apk'],
      );

      if (result == null || result.files.single == null) return;

      final file = result.files.single;
      
      // 2. Validate APK extension
      if (!file.name.toLowerCase().endsWith('.apk')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select an APK file'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // 3. Show remarks dialog
      final TextEditingController remarksController = TextEditingController();
      final TextEditingController versionController = TextEditingController();
      
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Upload APK'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('File: ${file.name}'),
                Text('Size: ${(file.size / 1024 / 1024).toStringAsFixed(2)} MB'),
                const SizedBox(height: 16),
                TextField(
                  controller: versionController,
                  decoration: const InputDecoration(
                    labelText: 'Version (Optional)',
                    hintText: 'e.g., 1.0.2',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: remarksController,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (Optional)',
                    hintText: 'e.g., Bug fixes, new features',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Upload'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      final remarks = remarksController.text.trim();
      final version = versionController.text.trim();

      // 4. Show upload progress dialog
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Uploading APK...'),
            ],
          ),
        ),
      );

      // 5. Upload to Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('apk_files')
          .child('${DateTime.now().millisecondsSinceEpoch}_${file.name}');

      UploadTask uploadTask;
      if (kIsWeb) {
        uploadTask = storageRef.putData(file.bytes!);
      } else {
        uploadTask = storageRef.putFile(File(file.path!));
      }

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // 6. Create AppApk object
      final currentUser = context.read<AuthProvider>().currentUser;
      final apk = AppApk(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fileName: file.name,
        fileUrl: downloadUrl,
        fileSizeBytes: file.size,
        remarks: remarks,
        version: version,
        uploadedAt: DateTime.now(),
        uploadedBy: currentUser?.email ?? 'Unknown',
      );

      // 7. Add to list
      setState(() {
        _apks.add(apk);
      });

      // Close loading dialog
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // 8. Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('APK "${file.name}" uploaded successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _removeApk(AppApk apk) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove APK'),
        content: Text('Are you sure you want to remove "${apk.fileName}"?\n\nThis action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Removing APK...'),
            ],
          ),
        ),
      );

      // Delete from Firebase Storage
      try {
        final storageRef = FirebaseStorage.instance.refFromURL(apk.fileUrl);
        await storageRef.delete();
      } catch (e) {
        // File might already be deleted, continue anyway
        print('Error deleting file from storage: $e');
      }

      // Remove from list
      setState(() {
        _apks.removeWhere((a) => a.id == apk.id);
      });

      // Close loading dialog
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('APK "${apk.fileName}" removed successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Remove failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickDate(BuildContext context, bool isCreatedDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isCreatedDate ? _createdDate : (_deployedDate ?? DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        if (isCreatedDate) {
          _createdDate = picked;
        } else {
          _deployedDate = picked;
        }
      });
    }
  }

  Future<bool> _showUpdateConfirmation() async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Update'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Are you sure you want to update this app?'),
            const SizedBox(height: 16),
            Text(
              'App: ${_nameController.text}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'This will update all app information and settings.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Update'),
          ),
        ],
      ),
    ) ?? false;
  }

  Future<void> _addTeamMember() async {
    final TextEditingController nameController = TextEditingController();
    
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Team Member'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Member Name',
            hintText: 'Enter team member name',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameController.text.trim().isNotEmpty) {
                Navigator.pop(context, nameController.text.trim());
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        _teamMembers.add(result);
      });
    }
  }


  void _removeTeamMember(int index) {
    setState(() {
      _teamMembers.removeAt(index);
    });
  }

  Future<void> _addUpdate() async {
    final TextEditingController descriptionController = TextEditingController();
    String selectedType = 'Update';
    
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Update'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type Dropdown
              DropdownButtonFormField<String>(
                value: selectedType,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  prefixIcon: Icon(Icons.category),
                ),
                items: const [
                  DropdownMenuItem(value: 'Update', child: Text('Update')),
                  DropdownMenuItem(value: 'Bug Fix', child: Text('Bug Fix')),
                  DropdownMenuItem(value: 'Feature', child: Text('Feature')),
                  DropdownMenuItem(value: 'Feedback', child: Text('Feedback')),
                ],
                onChanged: (value) {
                  setDialogState(() {
                    selectedType = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              // Description
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter update details',
                  prefixIcon: Icon(Icons.description),
                ),
                maxLines: 3,
                autofocus: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (descriptionController.text.trim().isNotEmpty) {
                  Navigator.pop(context, {
                    'type': selectedType,
                    'description': descriptionController.text.trim(),
                  });
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      final currentUser = context.read<AuthProvider>().currentUser;
      final newUpdate = AppUpdate(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: result['type']!,
        description: result['description']!,
        timestamp: DateTime.now(),
        addedBy: currentUser?.email ?? 'Unknown',
      );
      
      setState(() {
        _updates.insert(0, newUpdate); // Add to beginning for latest first
      });
    }
  }

  void _removeUpdate(int index) {
    setState(() {
      _updates.removeAt(index);
    });
  }

  Future<void> _uploadDocument() async {
    // Check document limit
    if (_documents.length >= 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 10 documents allowed per app'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      // Pick file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      
      // Validate file size (10MB max)
      if (file.size > 10 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File size must be less than 10MB'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Show upload dialog with remarks
      final TextEditingController remarksController = TextEditingController();
      final remarks = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Upload Document'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('File: ${file.name}'),
              Text('Size: ${(file.size / 1024).toStringAsFixed(2)} KB'),
              const SizedBox(height: 16),
              TextField(
                controller: remarksController,
                decoration: const InputDecoration(
                  labelText: 'Remarks (Optional)',
                  hintText: 'Add notes about this document',
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, remarksController.text.trim()),
              child: const Text('Upload'),
            ),
          ],
        ),
      );

      if (remarks == null) return;

      // Show loading
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Uploading document...'),
                ],
              ),
            ),
          ),
        ),
      );

      // Upload to Firebase Storage
      final storage = FirebaseStorage.instance;
      final currentUser = context.read<AuthProvider>().currentUser;
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${timestamp}_${file.name}';
      final ref = storage.ref().child('app_documents/$fileName');
      
      await ref.putData(file.bytes!);
      final downloadUrl = await ref.getDownloadURL();

      // Determine file type
      String fileType = 'other';
      final extension = file.extension?.toLowerCase();
      if (extension == 'pdf') {
        fileType = 'pdf';
      } else if (extension == 'doc' || extension == 'docx') {
        fileType = 'word';
      } else if (extension == 'png' || extension == 'jpg' || extension == 'jpeg') {
        fileType = 'image';
      }

      // Create document model
      final document = AppDocument(
        id: timestamp.toString(),
        fileName: file.name,
        fileUrl: downloadUrl,
        fileType: fileType,
        fileSizeBytes: file.size,
        remarks: remarks,
        uploadedAt: DateTime.now(),
        uploadedBy: currentUser?.email ?? 'Unknown',
      );

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Add to list
      setState(() {
        _documents.add(document);
      });

      // Show success
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Document "${file.name}" uploaded successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _removeDocument(int index) {
    setState(() {
      _documents.removeAt(index);
    });
  }

  Future<void> _viewDocument(AppDocument doc) async {
    try {
      final uri = Uri.parse(doc.fileUrl);
      await launchUrl(
        uri,
        mode: LaunchMode.platformDefault,
        webOnlyWindowName: '_blank',  // Opens in new tab
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open document: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveApp() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Show confirmation dialog for updates (not for new apps)
    if (isEditMode) {
      final confirmed = await _showUpdateConfirmation();
      if (!confirmed) {
        return;
      }
    }

    // Validate at least one type is selected
    if (_selectedTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one app type'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validate type-specific fields
    if (_selectedTypes.contains(AppConstants.appTypeWeb)) {
      if (_ipAddressController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter IP Address for web app'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    // Validate project bucket selection (mandatory)
    if (_selectedBucketId == null || _selectedBucketId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a project bucket'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // APK is now optional for mobile apps
    // No validation needed

    // Build web URL
    String? webUrl;
    if (_selectedTypes.contains(AppConstants.appTypeWeb)) {
      webUrl = _portController.text.isNotEmpty
          ? '${_ipAddressController.text}:${_portController.text}'
          : _ipAddressController.text;
    }

    // Get current user for owner if not set
    final currentUser = context.read<AuthProvider>().currentUser;
    final ownerId = _selectedOwnerId ?? currentUser?.uid;
    final ownerEmail = currentUser?.email;

    // Show progress dialog
    if (mounted) {
      ProgressDialog.show(
        context,
        message: 'Preparing to save...',
      );
    }

    try {
      // Upload web icon if selected (before creating app model)
      if (_webIconFile != null && kIsWeb) {
        if (mounted) {
          ProgressDialog.updateMessage(context, 'Uploading icon...');
        }
        
        try {
          final fileName = '${DateTime.now().millisecondsSinceEpoch}_icon.png';
          final storageRef = FirebaseStorage.instance
              .ref()
              .child('app_icons')
              .child(fileName);
          
          final uploadTask = storageRef.putData(_webIconFile!.bytes!);
          final snapshot = await uploadTask;
          final downloadUrl = await snapshot.ref.getDownloadURL();
          
          // Update existing icon URL
          _existingIconUrl = downloadUrl;
        } catch (e) {
          if (mounted) {
            ProgressDialog.hide(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Icon upload failed: ${e.toString()}'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return; // Don't save if icon upload fails
        }
      }

    // Create app model (after icon upload so iconUrl is updated)
    final app = AppModel(
      id: widget.app?.id ?? '',
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      iconUrl: _existingIconUrl ?? '',
      types: _selectedTypes.toList(),
      webUrl: webUrl,
      apkUrl: null, // Deprecated - using apks list now
      apks: _apks, // New: Multiple APKs
      techStack: _techStackController.text.trim(),
      customer: _customerController.text.trim(),
      createdAt: _createdDate,
      deployedOn: _deployedDate,
      gitRepoUrl: _gitRepoController.text.trim().isEmpty 
          ? null 
          : _gitRepoController.text.trim(),
      ownerId: ownerId,
      ownerEmail: ownerEmail,
      teamMembers: _teamMembers,
      documents: _documents,
      updates: _updates,
      bucketId: _selectedBucketId,
      bucketName: _selectedBucketName,
    );

    // Create secret model if credentials provided
    AppSecretModel? secret;
    if (_adminUsernameController.text.isNotEmpty ||
        _adminPasswordController.text.isNotEmpty) {
      secret = AppSecretModel(
        appId: widget.app?.id ?? '',
        adminUsername: _adminUsernameController.text.trim(),
        adminPassword: _adminPasswordController.text.trim(),
      );
    }

      // Save app
      final appProvider = context.read<AppProvider>();
      bool success;

      if (mounted) {
        ProgressDialog.updateMessage(
          context,
          isEditMode ? 'Updating app...' : 'Saving app...',
        );
      }

      if (isEditMode) {
        success = await appProvider.updateApp(
          appId: widget.app!.id,
          app: app,
          secret: secret,
          iconFile: _iconFile,
        );
      } else {
        success = await appProvider.addApp(
          app: app,
          secret: secret,
          iconFile: _iconFile,
        );
      }

      if (!mounted) return;

      // Hide progress dialog
      ProgressDialog.hide(context);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditMode
                  ? AppConstants.successAppUpdated
                  : AppConstants.successAppAdded,
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appProvider.errorMessage ?? 'Failed to save app',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      // Hide progress dialog on error
      if (mounted) {
        ProgressDialog.hide(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _customerController.dispose();
    _techStackController.dispose();
    _adminUsernameController.dispose();
    _adminPasswordController.dispose();
    _ipAddressController.dispose();
    _portController.dispose();
    _gitRepoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit App' : 'Add New App'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // General Section
            Text(
              'General Information',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // App Name
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'App Name *',
                prefixIcon: Icon(Icons.apps),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter app name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description *',
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter description';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Project Bucket Dropdown (NEW)
            if (_loadingBuckets)
              const LinearProgressIndicator()
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    value: _availableBuckets.any((b) => b.id == _selectedBucketId) 
                        ? _selectedBucketId 
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Project Bucket *',
                      prefixIcon: Icon(Icons.folder_special),
                      hintText: 'Select project category',
                    ),
                    items: _availableBuckets.map((bucket) {
                      return DropdownMenuItem<String>(
                        value: bucket.id,
                        child: Row(
                          children: [
                            Text(
                              bucket.name,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: !bucket.isActive ? Colors.grey : null,
                                decoration: !bucket.isActive ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            if (!bucket.isActive)
                              Text(
                                ' (Inactive)',
                                style: TextStyle(
                                  color: Colors.orange.shade800,
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedBucketId = value;
                        _selectedBucketName = _availableBuckets
                            .firstWhere((b) => b.id == value)
                            .name;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select a project bucket';
                      }
                      return null;
                    },
                  ),
                  // Warning for inactive bucket
                  if (_selectedBucketId != null && 
                      _availableBuckets.any((b) => b.id == _selectedBucketId && !b.isActive))
                    Padding(
                      padding: const EdgeInsets.only(top: 8, left: 12),
                      child: Text(
                        '⚠️ Warning: Selected bucket is inactive',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 16),

            // Customer
            TextFormField(
              controller: _customerController,
              decoration: const InputDecoration(
                labelText: 'Customer *',
                prefixIcon: Icon(Icons.business),
                hintText: 'Client or company name',
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter customer name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Project Owner Dropdown (NEW)
            if (_loadingUsers)
              const LinearProgressIndicator()
            else
              DropdownButtonFormField<String>(
                value: _availableUsers.any((u) => u.uid == _selectedOwnerId) 
                    ? _selectedOwnerId 
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Project Owner *',
                  prefixIcon: Icon(Icons.person),
                  hintText: 'Select responsible team member',
                ),
                items: _availableUsers.map((user) {
                  final currentUser = context.read<AuthProvider>().currentUser;
                  final isCurrentUser = user.uid == currentUser?.uid;
                  
                  return DropdownMenuItem<String>(
                    value: user.uid,
                    child: Text(
                      '${user.email}${isCurrentUser ? ' (You)' : ''}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedOwnerId = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a project owner';
                  }
                  return null;
                },
              ),
            const SizedBox(height: 16),

            // Tech Stack
            TextFormField(
              controller: _techStackController,
              decoration: const InputDecoration(
                labelText: 'Tech Stack',
                prefixIcon: Icon(Icons.code),
                hintText: 'e.g., React, Node.js, MongoDB',
              ),
            ),
            const SizedBox(height: 16),

            // Git Repository URL (NEW)
            TextFormField(
              controller: _gitRepoController,
              decoration: const InputDecoration(
                labelText: 'Git Repository URL',
                prefixIcon: Icon(Icons.link),
                hintText: 'https://github.com/username/repo',
              ),
              validator: (value) {
                if (value != null && value.isNotEmpty) {
                  if (!value.startsWith('http://') && !value.startsWith('https://')) {
                    return 'Please enter a valid URL';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 24),

            // Dates Section (NEW)
            Text(
              'Dates',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Created On Date
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Created On *'),
              subtitle: Text(DateFormat('MMM dd, yyyy').format(_createdDate)),
              trailing: IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _pickDate(context, true),
              ),
              tileColor: Colors.grey[100],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 12),

            // Deployed On Date
            ListTile(
              leading: const Icon(Icons.cloud_upload),
              title: const Text('Deployed On (Optional)'),
              subtitle: Text(_deployedDate != null 
                  ? DateFormat('MMM dd, yyyy').format(_deployedDate!)
                  : 'Not set'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_deployedDate != null)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() {
                          _deployedDate = null;
                        });
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _pickDate(context, false),
                  ),
                ],
              ),
              tileColor: Colors.grey[100],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 24),

            // App Type Section
            Text(
              'App Type',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Select one or both types',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),

            // Type Checkboxes (Multi-select)
            Card(
              child: Column(
                children: [
                  CheckboxListTile(
                    title: const Text('Web Application'),
                    subtitle: const Text('Accessible via browser'),
                    secondary: const Icon(Icons.language, color: Colors.blue),
                    value: _selectedTypes.contains(AppConstants.appTypeWeb),
                    onChanged: (bool? value) {
                      setState(() {
                        if (value == true) {
                          _selectedTypes.add(AppConstants.appTypeWeb);
                        } else {
                          _selectedTypes.remove(AppConstants.appTypeWeb);
                        }
                      });
                    },
                  ),
                  const Divider(height: 1),
                  CheckboxListTile(
                    title: const Text('Mobile Application'),
                    subtitle: const Text('Android APK download'),
                    secondary: const Icon(Icons.android, color: Colors.green),
                    value: _selectedTypes.contains(AppConstants.appTypeMobile),
                    onChanged: (bool? value) {
                      setState(() {
                        if (value == true) {
                          _selectedTypes.add(AppConstants.appTypeMobile);
                        } else {
                          _selectedTypes.remove(AppConstants.appTypeMobile);
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Conditional Fields based on Type
            if (_selectedTypes.contains(AppConstants.appTypeWeb)) ...[
              // Web App Fields
              TextFormField(
                controller: _ipAddressController,
                decoration: const InputDecoration(
                  labelText: 'IP Address / Domain *',
                  prefixIcon: Icon(Icons.language),
                  hintText: 'e.g., 192.168.1.100 or example.com',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _portController,
                decoration: const InputDecoration(
                  labelText: 'Port Number',
                  prefixIcon: Icon(Icons.settings_ethernet),
                  hintText: 'e.g., 8080',
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
            ],
            // Show APK section if Mobile type is selected OR if there are existing APKs
            if (_selectedTypes.contains(AppConstants.appTypeMobile) || _apks.isNotEmpty) ...[
              const SizedBox(height: 16),
              
              // APK Files Section Header
              Row(
                children: [
                  const Icon(Icons.android, color: Colors.green),
                  const SizedBox(width: 8),
                  Text(
                    'APK Files (${_apks.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Warning if Mobile type not selected but APKs exist
              if (!_selectedTypes.contains(AppConstants.appTypeMobile) && _apks.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    border: Border.all(color: Colors.orange.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning, color: Colors.orange.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Mobile type is not selected. Check "Mobile" above to upload new APKs.',
                          style: TextStyle(
                            color: Colors.orange.shade900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              
              // List of uploaded APKs
              if (_apks.isNotEmpty)
                ..._apks.map((apk) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Colors.green,
                      child: Icon(Icons.android, color: Colors.white),
                    ),
                    title: Text(
                      apk.fileName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text('Size: ${(apk.fileSizeBytes / 1024 / 1024).toStringAsFixed(2)} MB'),
                        if (apk.version.isNotEmpty)
                          Text('Version: ${apk.version}'),
                        if (apk.remarks.isNotEmpty)
                          Text('Remarks: ${apk.remarks}', 
                            style: TextStyle(color: Colors.grey[600]),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        Text(
                          'Uploaded: ${DateFormat('MMM dd, yyyy HH:mm').format(apk.uploadedAt)} by ${apk.uploadedBy}',
                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.download),
                          onPressed: () async {
                            try {
                              await launchUrl(
                                Uri.parse(apk.fileUrl),
                                mode: LaunchMode.platformDefault,
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Could not download: ${e.toString()}'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                          tooltip: 'Download APK',
                          color: Colors.blue,
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _removeApk(apk),
                          tooltip: 'Remove APK',
                          color: Colors.red,
                        ),
                      ],
                    ),
                    isThreeLine: true,
                  ),
                )).toList(),
              
              // Upload APK Button - only show if Mobile type is selected
              if (_selectedTypes.contains(AppConstants.appTypeMobile)) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _uploadApk,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Upload APK'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                
                const SizedBox(height: 8),
                Text(
                  'You can upload multiple APK files (e.g., different versions)',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ],
              
              const SizedBox(height: 16),
            ],

            // App Icon Section
            Text(
              'App Icon',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (_iconFile != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          _iconFile!,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      )
                    else if (_webIconFile != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          _webIconFile!.bytes!,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      )
                    else if (_existingIconUrl != null && _existingIconUrl!.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          _existingIconUrl!,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.image, size: 50),
                      ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _pickIcon,
                      icon: const Icon(Icons.image),
                      label: const Text('Select Icon'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Admin Credentials Section
            Text(
              'Admin Credentials (Optional)',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.red[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'These credentials will only be visible to admin users',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _adminUsernameController,
              decoration: const InputDecoration(
                labelText: 'Admin Username',
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 16),

            // Password with visibility toggle
            TextFormField(
              controller: _adminPasswordController,
              decoration: InputDecoration(
                labelText: 'Admin Password',
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(
                    _showAdminPassword ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _showAdminPassword = !_showAdminPassword;
                    });
                  },
                ),
              ),
              obscureText: !_showAdminPassword,
            ),
            const SizedBox(height: 32),

            // Team Members Section
            Text(
              'Team Members',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add team member names working on this project',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),

            // Add Team Member Button
            OutlinedButton.icon(
              onPressed: _addTeamMember,
              icon: const Icon(Icons.person_add),
              label: const Text('Add Team Member'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 16),

            // Team Members List
            if (_teamMembers.isNotEmpty)
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _teamMembers.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          _teamMembers[index][0].toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(_teamMembers[index]),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _removeTeamMember(index),
                      ),
                    );
                  },
                ),
              ),
            if (_teamMembers.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.grey[600]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No team members added yet',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 32),

            // Updates/Activity Log Section
            Text(
              'Updates & Activity Log',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Track updates, bug fixes, features, and feedback',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),

            // Add Update Button
            OutlinedButton.icon(
              onPressed: _addUpdate,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Add Update'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 16),

            // Updates Timeline
            if (_updates.isNotEmpty)
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _updates.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final update = _updates[index];
                    Color typeColor;
                    IconData typeIcon;
                    
                    switch (update.type) {
                      case 'Bug Fix':
                        typeColor = Colors.red;
                        typeIcon = Icons.bug_report;
                        break;
                      case 'Feature':
                        typeColor = Colors.green;
                        typeIcon = Icons.new_releases;
                        break;
                      case 'Feedback':
                        typeColor = Colors.orange;
                        typeIcon = Icons.feedback;
                        break;
                      default: // Update
                        typeColor = Colors.blue;
                        typeIcon = Icons.update;
                    }
                    
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: typeColor.withOpacity(0.1),
                        child: Icon(typeIcon, color: typeColor, size: 20),
                      ),
                      title: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: typeColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              update.type,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: typeColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            DateFormat('MMM dd, yyyy').format(update.timestamp),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(update.description),
                          const SizedBox(height: 4),
                          Text(
                            'By ${update.addedBy}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _removeUpdate(index),
                      ),
                    );
                  },
                ),
              ),
            if (_updates.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.grey[600]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No updates added yet',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 32),

            // Documents Section
            Text(
              'Documents',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload and manage documents (PDF, Word, Images) - Max 10 files, 10MB each',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),

            // Upload Document Button
            OutlinedButton.icon(
              onPressed: _uploadDocument,
              icon: const Icon(Icons.upload_file),
              label: Text('Upload Document (${_documents.length}/10)'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 16),

            // Documents List
            if (_documents.isNotEmpty)
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _documents.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final doc = _documents[index];
                    IconData fileIcon;
                    Color iconColor;
                    
                    switch (doc.fileType) {
                      case 'pdf':
                        fileIcon = Icons.picture_as_pdf;
                        iconColor = Colors.red;
                        break;
                      case 'word':
                        fileIcon = Icons.description;
                        iconColor = Colors.blue;
                        break;
                      case 'image':
                        fileIcon = Icons.image;
                        iconColor = Colors.green;
                        break;
                      default:
                        fileIcon = Icons.insert_drive_file;
                        iconColor = Colors.grey;
                    }
                    
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: iconColor.withOpacity(0.1),
                        child: Icon(fileIcon, color: iconColor, size: 24),
                      ),
                      title: Text(
                        doc.fileName,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            '${(doc.fileSizeBytes / 1024).toStringAsFixed(2)} KB',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          if (doc.remarks.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              doc.remarks,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                          const SizedBox(height: 2),
                          Text(
                            'Uploaded by ${doc.uploadedBy} on ${DateFormat('MMM dd, yyyy').format(doc.uploadedAt)}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.open_in_new, size: 20),
                            tooltip: 'View/Download',
                            onPressed: () => _viewDocument(doc),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                            tooltip: 'Delete',
                            onPressed: () => _removeDocument(index),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            if (_documents.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.grey[600]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No documents uploaded yet',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 32),

            // Save Button
            Consumer<AppProvider>(
              builder: (context, appProvider, _) {
                return FilledButton(
                  onPressed: appProvider.isLoading ? null : _saveApp,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: appProvider.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isEditMode ? 'Update App' : 'Add App',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
