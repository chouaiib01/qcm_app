import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';

/// Round profile picture. If [base64] is empty, shows initials with
/// a purple gradient. Tapping calls [onPick] to let the parent open
/// the picker.
class ProfilePhotoPicker extends StatefulWidget {
  final String base64;
  final String initials;
  final double size;
  final VoidCallback? onPick;
  final ValueChanged<String>? onImagePicked;
  final bool editable;

  const ProfilePhotoPicker({
    super.key,
    required this.base64,
    required this.initials,
    this.size = 110,
    this.onPick,
    this.onImagePicked,
    this.editable = true,
  });

  @override
  State<ProfilePhotoPicker> createState() => _ProfilePhotoPickerState();
}

class _ProfilePhotoPickerState extends State<ProfilePhotoPicker> {
  final ImagePicker _picker = ImagePicker();

  ImageProvider? _decode(String b64) {
    if (b64.isEmpty) return null;
    try {
      return MemoryImage(base64Decode(b64));
    } catch (_) {
      return null;
    }
  }

  Future<void> _showSourceSheet() async {
    if (!widget.editable) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: AppColors.purple600),
                title: Text('Choose from gallery',
                    style: AppTextStyles.bodyBold),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded,
                    color: AppColors.purple600),
                title: Text('Take a photo',
                    style: AppTextStyles.bodyBold),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source != null) {
      widget.onPick?.call();
      if (widget.onImagePicked != null) {
        await _pick(source, widget.onImagePicked!);
      }
    }
  }

  Future<void> _pick(ImageSource source, ValueChanged<String> onPicked) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final b64 = base64Encode(bytes);
      onPicked(b64);
    } catch (e) {
      debugPrint('Image picker error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _decode(widget.base64);
    return GestureDetector(
      onTap: _showSourceSheet,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: image == null
                  ? const LinearGradient(
                      colors: [Colors.white, AppColors.purple100],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              image: image != null
                  ? DecorationImage(image: image, fit: BoxFit.cover)
                  : null,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: AppColors.shadowGlow,
            ),
            child: image == null
                ? Center(
                    child: Text(
                      widget.initials.toUpperCase(),
                      style: AppTextStyles.displayLarge.copyWith(
                        color: AppColors.purple800,
                        fontSize: widget.size * 0.32,
                      ),
                    ),
                  )
                : null,
          ),
          if (widget.editable)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: widget.size * 0.32,
                height: widget.size * 0.32,
                decoration: BoxDecoration(
                  color: AppColors.purple600,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: AppColors.shadowSm,
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
        ],
      ),
    );
  }
}