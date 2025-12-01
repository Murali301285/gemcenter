import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/project_bucket_model.dart';
import '../../providers/project_bucket_provider.dart';
import '../../providers/auth_provider.dart';

class ManageProjectBucketsScreen extends StatefulWidget {
  const ManageProjectBucketsScreen({super.key});

  @override
  State<ManageProjectBucketsScreen> createState() => _ManageProjectBucketsScreenState();
}

class _ManageProjectBucketsScreenState extends State<ManageProjectBucketsScreen> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bucketProvider = context.watch<ProjectBucketProvider>();
    final authProvider = context.read<AuthProvider>();

    // Filter buckets based on search
    final buckets = bucketProvider.buckets.where((bucket) {
      if (_searchQuery.isEmpty) return true;
      return bucket.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          bucket.remarks.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Project Buckets'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Migrate Data',
            onPressed: _showMigrationDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).primaryColor.withOpacity(0.05),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search buckets...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),

          // Bucket List
          Expanded(
            child: buckets.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _searchQuery.isEmpty ? Icons.folder_open : Icons.search_off,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty
                              ? 'No buckets yet'
                              : 'No buckets found',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                        if (_searchQuery.isEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Create your first bucket to organize apps',
                            style: TextStyle(color: Colors.grey[500]),
                          ),
                        ],
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: buckets.length,
                    itemBuilder: (context, index) {
                      final bucket = buckets[index];
                      return _BucketCard(
                        bucket: bucket,
                        onEdit: () => _showEditBucketDialog(bucket),
                        onDelete: () => _showDeleteConfirmation(bucket),
                        onToggleActive: () => _toggleBucketActive(bucket),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddBucketDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Bucket'),
      ),
    );
  }

  // Show Migration Dialog
  void _showMigrationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Migrate Existing Apps'),
        content: const Text(
          'This will move all apps without a bucket to a default "Uncategorized" bucket.\n\n'
          'Do you want to proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _migrateData();
            },
            child: const Text('Migrate'),
          ),
        ],
      ),
    );
  }

  // Execute Migration
  Future<void> _migrateData() async {
    final authProvider = context.read<AuthProvider>();
    final bucketProvider = context.read<ProjectBucketProvider>();
    
    final count = await bucketProvider.migrateAppsToDefaultBucket(
      authProvider.currentUser?.email ?? 'Unknown',
    );
    
    if (!mounted) return;
    
    if (count >= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Migration complete. $count apps moved.'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(bucketProvider.errorMessage ?? 'Migration failed'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Show Add Bucket Dialog
  void _showAddBucketDialog() {
    final nameController = TextEditingController();
    final remarksController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Project Bucket'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Bucket Name *',
                  prefixIcon: Icon(Icons.folder),
                  hintText: 'e.g., Internal Tools',
                ),
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter bucket name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: remarksController,
                decoration: const InputDecoration(
                  labelText: 'Remarks (Optional)',
                  prefixIcon: Icon(Icons.notes),
                  hintText: 'Description or notes',
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context);
                await _addBucket(
                  nameController.text.trim(),
                  remarksController.text.trim(),
                );
              }
            },
            child: const Text('Add Bucket'),
          ),
        ],
      ),
    );
  }

  // Show Edit Bucket Dialog
  void _showEditBucketDialog(ProjectBucketModel bucket) {
    final nameController = TextEditingController(text: bucket.name);
    final remarksController = TextEditingController(text: bucket.remarks);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Project Bucket'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Bucket Name *',
                  prefixIcon: Icon(Icons.folder),
                ),
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter bucket name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: remarksController,
                decoration: const InputDecoration(
                  labelText: 'Remarks (Optional)',
                  prefixIcon: Icon(Icons.notes),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context);
                await _updateBucket(
                  bucket,
                  nameController.text.trim(),
                  remarksController.text.trim(),
                );
              }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  // Show Delete Confirmation
  void _showDeleteConfirmation(ProjectBucketModel bucket) async {
    // First, check app count
    final bucketProvider = context.read<ProjectBucketProvider>();
    final appCount = await bucketProvider.getAppCount(bucket.id);

    if (!mounted) return;

    if (appCount > 0) {
      // Cannot delete - show warning
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cannot Delete Bucket'),
          content: Text(
            'This bucket cannot be deleted because it has $appCount app(s) assigned to it.\n\n'
            'Please reassign or delete those apps first.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    // Can delete - show confirmation
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Bucket'),
        content: Text('Are you sure you want to delete "${bucket.name}"?\n\nThis action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteBucket(bucket);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // Add Bucket
  Future<void> _addBucket(String name, String remarks) async {
    final authProvider = context.read<AuthProvider>();
    final bucketProvider = context.read<ProjectBucketProvider>();

    final success = await bucketProvider.addBucket(
      name: name,
      remarks: remarks,
      createdBy: authProvider.currentUser?.email ?? 'Unknown',
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bucket added successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(bucketProvider.errorMessage ?? 'Failed to add bucket'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Update Bucket
  Future<void> _updateBucket(
    ProjectBucketModel bucket,
    String name,
    String remarks,
  ) async {
    final authProvider = context.read<AuthProvider>();
    final bucketProvider = context.read<ProjectBucketProvider>();

    final success = await bucketProvider.updateBucket(
      bucketId: bucket.id,
      name: name,
      remarks: remarks,
      isActive: bucket.isActive,
      updatedBy: authProvider.currentUser?.email ?? 'Unknown',
      originalBucket: bucket,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bucket updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(bucketProvider.errorMessage ?? 'Failed to update bucket'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Toggle Active Status
  Future<void> _toggleBucketActive(ProjectBucketModel bucket) async {
    final authProvider = context.read<AuthProvider>();
    final bucketProvider = context.read<ProjectBucketProvider>();

    final success = await bucketProvider.updateBucket(
      bucketId: bucket.id,
      name: bucket.name,
      remarks: bucket.remarks,
      isActive: !bucket.isActive,
      updatedBy: authProvider.currentUser?.email ?? 'Unknown',
      originalBucket: bucket,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            bucket.isActive
                ? 'Bucket deactivated'
                : 'Bucket activated',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(bucketProvider.errorMessage ?? 'Failed to update bucket'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Delete Bucket
  Future<void> _deleteBucket(ProjectBucketModel bucket) async {
    final bucketProvider = context.read<ProjectBucketProvider>();

    final success = await bucketProvider.deleteBucket(bucket.id);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bucket deleted successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(bucketProvider.errorMessage ?? 'Failed to delete bucket'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// Bucket Card Widget
class _BucketCard extends StatefulWidget {
  final ProjectBucketModel bucket;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleActive;

  const _BucketCard({
    required this.bucket,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleActive,
  });

  @override
  State<_BucketCard> createState() => _BucketCardState();
}

class _BucketCardState extends State<_BucketCard> {
  int _appCount = 0;
  bool _loadingCount = true;

  @override
  void initState() {
    super.initState();
    _loadAppCount();
  }

  Future<void> _loadAppCount() async {
    final bucketProvider = context.read<ProjectBucketProvider>();
    final count = await bucketProvider.getAppCount(widget.bucket.id);
    if (mounted) {
      setState(() {
        _appCount = count;
        _loadingCount = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: widget.bucket.isActive
              ? Colors.blue.shade100
              : Colors.grey.shade300,
          child: Icon(
            Icons.folder,
            color: widget.bucket.isActive
                ? Colors.blue.shade700
                : Colors.grey.shade600,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                widget.bucket.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            if (!widget.bucket.isActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Inactive',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.orange.shade900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.bucket.remarks.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                widget.bucket.remarks,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.apps, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  _loadingCount
                      ? 'Loading...'
                      : '$_appCount app${_appCount != 1 ? 's' : ''}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) {
            switch (value) {
              case 'edit':
                widget.onEdit();
                break;
              case 'toggle':
                widget.onToggleActive();
                break;
              case 'delete':
                widget.onDelete();
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, size: 20),
                  SizedBox(width: 12),
                  Text('Edit'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'toggle',
              child: Row(
                children: [
                  Icon(
                    widget.bucket.isActive
                        ? Icons.visibility_off
                        : Icons.visibility,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(widget.bucket.isActive ? 'Deactivate' : 'Activate'),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, size: 20, color: Colors.red),
                  SizedBox(width: 12),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
        isThreeLine: widget.bucket.remarks.isNotEmpty,
      ),
    );
  }
}
