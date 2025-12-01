import 'package:flutter/material.dart';

/// Reusable progress dialog for showing loading states
class ProgressDialog {
  static bool _isShowing = false;

  /// Show progress dialog with message
  static void show(BuildContext context, {String message = 'Loading...'}) {
    if (_isShowing) return;
    
    _isShowing = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 24),
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Update the message of the current progress dialog
  static void updateMessage(BuildContext context, String message) {
    if (!_isShowing) return;
    
    // Close current dialog
    Navigator.of(context, rootNavigator: true).pop();
    _isShowing = false;
    
    // Show new dialog with updated message
    show(context, message: message);
  }

  /// Hide progress dialog
  static void hide(BuildContext context) {
    if (!_isShowing) return;
    
    Navigator.of(context, rootNavigator: true).pop();
    _isShowing = false;
  }
}

/// Progress dialog with custom content
class CustomProgressDialog extends StatelessWidget {
  final String message;
  final String? subtitle;
  final double? progress;

  const CustomProgressDialog({
    super.key,
    required this.message,
    this.subtitle,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Progress indicator
              if (progress != null)
                SizedBox(
                  width: 60,
                  height: 60,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 6,
                    backgroundColor: Colors.grey[200],
                  ),
                )
              else
                const SizedBox(
                  width: 60,
                  height: 60,
                  child: CircularProgressIndicator(
                    strokeWidth: 6,
                  ),
                ),
              
              const SizedBox(height: 24),
              
              // Main message
              Text(
                message,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              
              // Subtitle (optional)
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              
              // Progress percentage (if available)
              if (progress != null) ...[
                const SizedBox(height: 16),
                Text(
                  '${(progress! * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Show custom progress dialog
  static void show(
    BuildContext context, {
    required String message,
    String? subtitle,
    double? progress,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CustomProgressDialog(
        message: message,
        subtitle: subtitle,
        progress: progress,
      ),
    );
  }
}
