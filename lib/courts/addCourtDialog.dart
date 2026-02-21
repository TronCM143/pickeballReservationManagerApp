import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:day16_shopping/courts/courtVariables.dart'; // ← assuming this exists

Future<TempCourt?> showAddCourtDialog(
    BuildContext context, {
      Court? existingCourt,
    }) async {
  return showDialog<TempCourt>(
    context: context,
    barrierColor: Colors.black.withOpacity(0.55),
    builder: (dialogContext) {
      return _CourtDialogContent(existingCourt: existingCourt);
    },
  );
}

// Extract content into its own StatefulWidget → proper lifecycle
class _CourtDialogContent extends StatefulWidget {
  final Court? existingCourt;

  const _CourtDialogContent({this.existingCourt});

  @override
  State<_CourtDialogContent> createState() => _CourtDialogContentState();
}

class _CourtDialogContentState extends State<_CourtDialogContent> {
  late final TextEditingController nameCtrl;
  late final TextEditingController rateCtrl;
  late final FocusNode nameFocus;

  XFile? selectedNewImage;
  String? retainedImageUrl;
  bool isUploading = false;

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.existingCourt?.name ?? '');
    rateCtrl = TextEditingController(
      text: widget.existingCourt?.rate.toStringAsFixed(2) ?? '',
    );
    nameFocus = FocusNode();

    // Auto-focus
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (nameFocus.canRequestFocus && !nameFocus.hasPrimaryFocus) {
        nameFocus.requestFocus();
      }
    });

    retainedImageUrl = widget.existingCourt?.imageUrl;
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    rateCtrl.dispose();
    nameFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingCourt != null;

    return Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
            maxWidth: 420,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Text(
                        isEdit ? "Edit Court" : "Add Court",
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                 

                  // Name
                  _ModernTextField(
                    controller: nameCtrl,
                    label: "Court name *",
                    hint: "...",
                    focusNode: nameFocus,
                  ),
                  const SizedBox(height: 20),

                  // Rate
                  _ModernTextField(
                    controller: rateCtrl,
                    label: "Rate per hour *",
                    hint: "...",
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    prefixText: "₱ ",
                  ),
                  const SizedBox(height: 32),

                  // Image section (your existing logic)
                  Text(
                    "Court Photo",
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),

                  if (selectedNewImage != null)
                    _SelectedImagePreview(
                      file: selectedNewImage!,
                      onRemove: () => setState(() => selectedNewImage = null),
                    )
                  else if (retainedImageUrl != null && retainedImageUrl!.isNotEmpty)
                    _ExistingImagePreview(
                      url: retainedImageUrl!,
                      onRemove: () => setState(() => retainedImageUrl = null),
                    )
                  else
                    _ImagePickerButtons(
                      onCamera: () async {
                        final file = await ImagePicker().pickImage(
                          source: ImageSource.camera,
                          imageQuality: 78,
                          maxWidth: 1200,
                          maxHeight: 1200,
                        );
                        if (file != null && mounted) {
                          setState(() => selectedNewImage = file);
                        }
                      },
                      onGallery: () async {
                        final file = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 78,
                          maxWidth: 1200,
                          maxHeight: 1200,
                        );
                        if (file != null && mounted) {
                          setState(() => selectedNewImage = file);
                        }
                      },
                    ),

                  const SizedBox(height: 36),

                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text("Cancel"),
                      ),
                      const SizedBox(width: 12),
                      _SaveButton(
                        isUploading: isUploading,
                        isEdit: isEdit,
                        onPressed: () async {
                          final name = nameCtrl.text.trim();
                          String rateText = rateCtrl.text.trim().replaceAll(',', '');

                          if (name.isEmpty) {
                            _showSnackBar(context, "Court name is required");
                            return;
                          }

                          if (rateText.isEmpty) {
                            _showSnackBar(context, "Rate is required");
                            return;
                          }

                          final rate = double.tryParse(rateText);
                          if (rate == null || rate <= 0) {
                            _showSnackBar(context, "Please enter a valid rate (> 0)");
                            return;
                          }

                          String? finalImageUrl = retainedImageUrl;

                          if (selectedNewImage != null) {
                            setState(() => isUploading = true);

                            try {
                              final bytes = await File(selectedNewImage!.path).readAsBytes();
                              final ext = selectedNewImage!.path.split('.').last.toLowerCase();
                              final timestamp = DateTime.now().millisecondsSinceEpoch;
                              final path = 'courts/court_$timestamp.$ext';

                              await Supabase.instance.client.storage.from('Pickleball').uploadBinary(
                                path,
                                bytes,
                                fileOptions: FileOptions(contentType: 'image/$ext', upsert: false),
                              );

                              finalImageUrl = Supabase.instance.client.storage.from('Pickleball').getPublicUrl(path);
                            } catch (e) {
                              if (mounted) {
                                _showSnackBar(context, "Failed to upload image");
                                setState(() => isUploading = false);
                              }
                              return;
                            } finally {
                              if (mounted) setState(() => isUploading = false);
                            }
                          }

                          // Pop without manual dispose — let framework handle it
                          Navigator.of(context).pop(
                            TempCourt(
                              name: name,
                              rate: rate,
                              imageUrl: finalImageUrl ?? '',
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ));
    }

}
class _ExistingImagePreview extends StatelessWidget {
  final String url;
  final VoidCallback onRemove;

  const _ExistingImagePreview({required this.url, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.network(
              url,
              fit: BoxFit.cover,
              width: double.infinity,
              errorBuilder: (context, error, stackTrace) => Container(
                color: Colors.grey.shade200,
                child: const Center(child: Icon(Icons.broken_image, size: 48, color: Colors.grey)),
              ),
            ),
          ),
        ),
        Positioned(
          top: -10,
          right: -10,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 20),
            ),
          ),
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────────
//  Rename button to _SaveButton (more accurate)
// ────────────────────────────────────────────────
class _SaveButton extends StatelessWidget {
  final bool isUploading;
  final bool isEdit;
  final VoidCallback onPressed;

  const _SaveButton({
    required this.isUploading,
    required this.isEdit,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isUploading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: isUploading
          ? const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
      )
          : Text(
        isEdit ? "Save Changes" : "Add Court",
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// ────────────────────────────────────────────────
//  Modern input field (inspired by shadcn / clean UI)
// ────────────────────────────────────────────────
class _ModernTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final String? prefixText;
  final FocusNode? focusNode;

  const _ModernTextField({
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.prefixText,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            prefixText: prefixText,
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.black, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────────
//  Image picker buttons row
// ────────────────────────────────────────────────
class _ImagePickerButtons extends StatelessWidget {
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  const _ImagePickerButtons({required this.onCamera, required this.onGallery});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.camera_alt_rounded, size: 18),
          label: const Text("Camera"),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            side: BorderSide(color: Colors.grey.shade400),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: onCamera,
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.photo_library_rounded, size: 18),
          label: const Text("Gallery"),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            side: BorderSide(color: Colors.grey.shade400),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: onGallery,
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────────
//  Selected image with nice remove button
// ────────────────────────────────────────────────
class _SelectedImagePreview extends StatelessWidget {
  final XFile file;
  final VoidCallback onRemove;

  const _SelectedImagePreview({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.file(
              File(file.path),
              fit: BoxFit.cover,
              width: double.infinity,
            ),
          ),
        ),
        Positioned(
          top: -8,
          right: -8,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  final bool isUploading;
  final VoidCallback onPressed;

  const _AddButton({required this.isUploading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isUploading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 1,
        shadowColor: Colors.black38,
      ),
      child: isUploading
          ? const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          color: Colors.white,
          strokeWidth: 2.5,
        ),
      )
          : const Text(
        "Add Court",
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }
}

void _showSnackBar(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}