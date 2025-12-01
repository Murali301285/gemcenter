import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_storage/firebase_storage.dart';

/// Widget to display Firebase Storage images using Firebase SDK
/// This bypasses CORS issues by using Firebase SDK instead of direct HTTP
class FirebaseStorageImage extends StatefulWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? errorWidget;
  final Widget? loadingWidget;

  const FirebaseStorageImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.errorWidget,
    this.loadingWidget,
  });

  @override
  State<FirebaseStorageImage> createState() => _FirebaseStorageImageState();
}

class _FirebaseStorageImageState extends State<FirebaseStorageImage> {
  String? _downloadUrl;
  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(FirebaseStorageImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    if (widget.imageUrl.isEmpty) {
      setState(() {
        _hasError = true;
        _isLoading = false;
        _errorMessage = 'Empty image URL';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      // Extract the storage path from the URL
      String storagePath = _extractStoragePath(widget.imageUrl);
      
      if (storagePath.isEmpty) {
        // If we can't extract path, use the URL directly
        setState(() {
          _downloadUrl = widget.imageUrl;
          _isLoading = false;
        });
        return;
      }

      // Get download URL using Firebase SDK
      final ref = FirebaseStorage.instance.ref(storagePath);
      final url = await ref.getDownloadURL();
      
      if (mounted) {
        setState(() {
          _downloadUrl = url;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading Firebase Storage image: $e');
      debugPrint('Image URL: ${widget.imageUrl}');
      
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
          _errorMessage = e.toString();
          // Try to use the original URL as fallback
          _downloadUrl = widget.imageUrl;
        });
      }
    }
  }

  String _extractStoragePath(String url) {
    try {
      // Extract path from Firebase Storage URL
      // Format: https://firebasestorage.googleapis.com/v0/b/BUCKET/o/PATH?alt=media&token=TOKEN
      final uri = Uri.parse(url);
      
      if (uri.host.contains('firebasestorage.googleapis.com')) {
        final pathSegments = uri.pathSegments;
        if (pathSegments.length >= 4 && pathSegments[0] == 'v0' && pathSegments[1] == 'b') {
          // Find the 'o' segment
          final oIndex = pathSegments.indexOf('o');
          if (oIndex != -1 && oIndex < pathSegments.length - 1) {
            // Join all segments after 'o' and decode
            final encodedPath = pathSegments.sublist(oIndex + 1).join('/');
            return Uri.decodeComponent(encodedPath);
          }
        }
      }
      
      return '';
    } catch (e) {
      debugPrint('Error extracting storage path: $e');
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrl.isEmpty) {
      return widget.errorWidget ??
          Icon(
            Icons.apps,
            size: 50,
            color: Colors.white.withOpacity(0.7),
          );
    }

    if (_isLoading) {
      return widget.loadingWidget ??
          Center(
            child: CircularProgressIndicator(
              color: Colors.white.withOpacity(0.7),
            ),
          );
    }

    if (_hasError && _downloadUrl == null) {
      return widget.errorWidget ??
          Icon(
            Icons.apps,
            size: 50,
            color: Colors.white.withOpacity(0.7),
          );
    }

    // Use the download URL to display the image
    return Image.network(
      _downloadUrl ?? widget.imageUrl,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return widget.loadingWidget ??
            Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
                color: Colors.white.withOpacity(0.7),
              ),
            );
      },
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Error displaying image: $error');
        return widget.errorWidget ??
            Icon(
              Icons.apps,
              size: 50,
              color: Colors.white.withOpacity(0.7),
            );
      },
    );
  }
}
