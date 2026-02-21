import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ManagerAccountScreen extends StatefulWidget {
  const ManagerAccountScreen({super.key});

  @override
  State<ManagerAccountScreen> createState() => _ManagerAccountScreenState();
}

class _ManagerAccountScreenState extends State<ManagerAccountScreen> {
  File? _image;           // local file (only during upload)
  String? _qrImageUrl;    // public URL from backend / Supabase
  bool _isLoading = true; // for initial fetch
  bool _uploading = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadCurrentQrCode(); // ← fetch existing QR on screen open
  }

  /// Fetch the current QR code URL from your backend
  Future<void> _loadCurrentQrCode() async {
    setState(() => _isLoading = true);

    try {
      final token = await _getToken();
      if (token == null) return;

      final uri = Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/account/qrcode/");

      final res = await http.get(
        uri,
        headers: {
          "Authorization": "Bearer $token",
          "Accept": "application/json",
        },
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final url = data['qrCode'] as String?;
        if (url != null && url.isNotEmpty && mounted) {
          setState(() => _qrImageUrl = url);
        }
      }
    } catch (e) {
      // silent fail — show placeholder
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("admin_access");
  }

  Future<String> _uploadToSupabase(File image) async {
    final supabase = Supabase.instance.client;
    final filePath = 'manager_qr/${DateTime.now().millisecondsSinceEpoch}.jpg';

    await supabase.storage.from('Pickleball').upload(
      filePath,
      image,
      fileOptions: const FileOptions(
        contentType: 'image/jpeg',
        cacheControl: '3600',
        upsert: false,
      ),
    );

    return supabase.storage.from('Pickleball').getPublicUrl(filePath);
  }

  Future<void> _pickAndUploadQR() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() {
      _uploading = true;
      _image = File(picked.path);
    });

    try {
      final publicUrl = await _uploadToSupabase(_image!);
      await _saveQrToBackend(publicUrl);

      setState(() {
        _qrImageUrl = publicUrl;
        _image = null; // clear local file after successful upload
      });

      _showMessage("QR Code updated successfully!");
    } catch (e) {
      _showMessage("Upload failed. Please try again.");
    } finally {
      setState(() => _uploading = false);
    }
  }

  Future<void> _saveQrToBackend(String imageUrl) async {
    final token = await _getToken();
    if (token == null) throw Exception("No token");

    final uri = Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/account/qrcode/");

    final res = await http.patch(
      uri,
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"qrCode": imageUrl}),
    );

    if (res.statusCode != 200) {
      throw Exception("Failed to save QR: ${res.statusCode} – ${res.body}");
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.blue.shade800,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          "QR Code Payment",
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.3),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue.shade900,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),

              // Text(
              //   "Payment QR Code",
              //   style: TextStyle(
              //     fontSize: 22,
              //     fontWeight: FontWeight.bold,
              //     color: Colors.blueGrey.shade900,
              //   ),
              // ),
              // const SizedBox(height: 8),
              // Text(
              //   "Upload or update the QR code customers will scan to pay",
              //   style: TextStyle(color: Colors.grey.shade700, fontSize: 15),
              // ),

              // const SizedBox(height: 28),


Center(child:  GestureDetector(
                onTap: _uploading || _isLoading ? null : _pickAndUploadQR,
                child: Container(
                  height: 260,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.blue.shade200, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.shade100.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: Colors.blue))
                      : _uploading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Colors.blue,
                                strokeWidth: 5,
                              ),
                            )
                          : _image != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: Image.file(_image!, fit: BoxFit.cover),
                                )
                              : _qrImageUrl != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(18),
                                      child: Image.network(
                                        _qrImageUrl!,
                                        fit: BoxFit.cover,
                                        loadingBuilder: (context, child, loadingProgress) {
                                          if (loadingProgress == null) return child;
                                          return const Center(child: CircularProgressIndicator(color: Colors.blue));
                                        },
                                        errorBuilder: (context, error, stackTrace) => const Center(
                                          child: Icon(Icons.broken_image_rounded, size: 60, color: Colors.grey),
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.qr_code_2_rounded,
                                            size: 72,
                                            color: Colors.blue.shade300,
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            "Tap to upload QR code",
                                            style: TextStyle(
                                              color: Colors.blueGrey.shade600,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            "Supported: JPG, PNG",
                                            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                                          ),
                                        ],
                                      ),
                                    ),
                ),
              ),),
             

              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton.icon(
                  onPressed: _uploading || _isLoading ? null : _pickAndUploadQR,
                  icon: const Icon(Icons.upload_rounded, size: 22),
                  label: const Text(
                    "Upload / Update QR Code",
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: 0.4),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                    elevation: 3,
                    shadowColor: Colors.blue.shade200,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}