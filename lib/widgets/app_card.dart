import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_model.dart';
import '../models/app_secret_model.dart';
import '../providers/auth_provider.dart';
import '../providers/app_provider.dart';
import '../services/app_launcher_service.dart';
import 'firebase_storage_image.dart';

class AppCard extends StatefulWidget {
  final AppModel app;

  const AppCard({super.key, required this.app});

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _isHovered = false;

  Future<void> _launchApp(BuildContext context) async {
    final launcher = AppLauncherService();
    final result = await launcher.launchApp(widget.app);

    if (!context.mounted) return;

    if (!result.success) {
      // Show dialog for blocked or error
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            result.action == LaunchAction.blocked
                ? 'Mobile App'
                : 'Error',
          ),
          content: Text(result.message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else {
      // Show success snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showAppDetails(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // App Icon and Name
                Row(
                  children: [
                    if (widget.app.iconUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          widget.app.iconUrl,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 60,
                            height: 60,
                            color: Colors.grey[300],
                            child: const Icon(Icons.apps, size: 30),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.apps, size: 30),
                      ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.app.name,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Multiple type badges in details
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: widget.app.types.map((type) {
                              final isWeb = type == 'WEB';
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: isWeb ? Colors.blue[100] : Colors.green[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  type,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isWeb ? Colors.blue[900] : Colors.green[900],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),

                // Description
                _buildDetailRow(
                  context,
                  'Description',
                  widget.app.description,
                  Icons.description_outlined,
                ),
                const SizedBox(height: 16),

                // Customer
                _buildDetailRow(
                  context,
                  'Customer',
                  widget.app.customer,
                  Icons.business_outlined,
                ),
                const SizedBox(height: 16),

                // Tech Stack
                _buildDetailRow(
                  context,
                  'Tech Stack',
                  widget.app.techStack,
                  Icons.code_outlined,
                ),
                const SizedBox(height: 16),

                // URL or APK
                if (widget.app.isWebApp && widget.app.webUrl != null)
                  _buildDetailRow(
                    context,
                    'Web URL',
                    widget.app.webUrl!,
                    Icons.link_outlined,
                  ),
                if (widget.app.isMobileApp && widget.app.apkUrl != null)
                  _buildDetailRow(
                    context,
                    'APK Available',
                    'Yes',
                    Icons.android_outlined,
                  ),

                // Admin Credentials (Admin Only)
                if (isAdmin) ...[
                  const Divider(height: 32),
                  Text(
                    'Admin Credentials',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.red[700],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<AppSecretModel?>(
                    future: context.read<AppProvider>().getAppSecret(widget.app.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasData && snapshot.data != null) {
                        return _AdminCredentialsWidget(secret: snapshot.data!);
                      }

                      return const Text('No credentials available');
                    },
                  ),
                ],

                const SizedBox(height: 24),

                // Launch Button
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _launchApp(context);
                  },
                  icon: const Icon(Icons.launch),
                  label: const Text('Launch App'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Get deterministic solid color based on app ID and name
  Color _getSolidBackground() {
    // 12 beautiful solid colors
    final colors = [
      Color(0xFF667eea), // Purple
      Color(0xFFf093fb), // Pink
      Color(0xFF4facfe), // Blue
      Color(0xFF43e97b), // Green
      Color(0xFFfa709a), // Rose
      Color(0xFF30cfd0), // Cyan
      Color(0xFFa8edea), // Mint
      Color(0xFFff9a9e), // Coral
      Color(0xFFffecd2), // Peach
      Color(0xFFff6e7f), // Salmon
      Color(0xFF21d4fd), // Sky Blue
      Color(0xFFf77062), // Orange
    ];

    // Use combination of app ID and name hash for better distribution
    final combinedHash = widget.app.id.hashCode + widget.app.name.hashCode;
    final colorIndex = combinedHash.abs() % colors.length;
    return colors[colorIndex];
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        transform: Matrix4.identity()..scale(_isHovered ? 1.05 : 1.0),
        child: Card(
          clipBehavior: Clip.antiAlias,
          elevation: _isHovered ? 4.0 : 1.0,
          margin: EdgeInsets.zero,
          child: Container(
            decoration: BoxDecoration(
              color: _getSolidBackground(),
            ),
            child: InkWell(
              onTap: () => _launchApp(context),
              onLongPress: () => _showAppDetails(context),
              hoverColor: Colors.black.withOpacity(0.05),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Bucket Name Badge (Top Center)
                    if (widget.app.bucketName != null)
                      Center(
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.app.bucketName!.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),

                    // Icon directly on colored background (transparent/overlay)
                    Expanded(
                      flex: 3,
                      child: Center(
                        child: widget.app.iconUrl.isNotEmpty
                            ? FirebaseStorageImage(
                                imageUrl: widget.app.iconUrl,
                                fit: BoxFit.contain,
                                loadingWidget: CircularProgressIndicator(
                                  color: Colors.white.withOpacity(0.7),
                                ),
                                errorWidget: Icon(
                                  Icons.apps,
                                  size: 50,
                                  color: Colors.white.withOpacity(0.7),
                                ),
                              )
                            : Icon(
                                Icons.apps,
                                size: 50,
                                color: Colors.white.withOpacity(0.7),
                              ),
                      ),
                    ),
                    
                    // Horizontal divider line
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.2),
                      ),
                    ),

                    // App Info on colored background
                    const SizedBox(height: 8), // Extra space above
                    
                    // App Name - Black text
                    Text(
                      widget.app.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12), // Extra space below

                    // App Type Badges - Dark with semi-transparent background
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: widget.app.types.map((type) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.black.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            type,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Admin Credentials Widget with reveal functionality
class _AdminCredentialsWidget extends StatefulWidget {
  final AppSecretModel secret;

  const _AdminCredentialsWidget({required this.secret});

  @override
  State<_AdminCredentialsWidget> createState() =>
      _AdminCredentialsWidgetState();
}

class _AdminCredentialsWidgetState extends State<_AdminCredentialsWidget> {
  bool _showPassword = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_outline, size: 16),
              const SizedBox(width: 8),
              const Text('Username: '),
              Expanded(
                child: Text(
                  widget.secret.adminUsername,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.lock_outline, size: 16),
              const SizedBox(width: 8),
              const Text('Password: '),
              Expanded(
                child: Text(
                  _showPassword
                      ? widget.secret.adminPassword
                      : '••••••••',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: Icon(
                  _showPassword ? Icons.visibility_off : Icons.visibility,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _showPassword = !_showPassword;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
