import 'dart:convert';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:day16_shopping/apis/psgc_service.dart';
import 'package:day16_shopping/courts/addCourtDialog.dart';
import 'package:day16_shopping/courts/areaSelector.dart';
import 'package:day16_shopping/courts/courtVariables.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// ─────────────────────────────────────────
/// API CALLS
/// ─────────────────────────────────────────
Future<String> createAreaApi({
  required String name,
  required double latitude,
  required double longitude,
  required String openingTime,
  required String closingTime,
  required String managerUid,
  required String areaImageUrl,
  required String accessToken,
  required List<String> address,
}) async {
  final uri =
      Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/areas/create/");
  final request = http.MultipartRequest("POST", uri)
    ..headers["Authorization"] = "Bearer $accessToken"
    ..fields["name"] = name
    ..fields["latitude"] = latitude.toString()
    ..fields["longitude"] = longitude.toString()
    ..fields["openingTime"] = openingTime
    ..fields["closingTime"] = closingTime
    ..fields["areaImageUrl"] = areaImageUrl
    ..fields["status"] = "inactive"
    ..fields["managerUid"] = managerUid
    ..fields["address"] = jsonEncode(address);

  final response = await request.send();
  final respBody = await response.stream.bytesToString();
  if (response.statusCode != 201) {
    throw Exception("Failed to create area: $respBody");
  }

  final json = jsonDecode(respBody);
  return json["areaId"];
}

Future<void> updateAreaApi({
  required String id,
  required String name,
  required double latitude,
  required double longitude,
  required String openingTime,
  required String closingTime,
  required String status,
  required String managerUid,
  required String areaImageUrl,
  required String accessToken,
  required List<String> address,
  List<Map<String, dynamic>>? newCourts,
}) async {
  final uri = Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/areas/$id/");

  final payload = {
    "name": name.trim(),
    "latitude": latitude.toString(),
    "longitude": longitude.toString(),
    "openingTime": openingTime,
    "closingTime": closingTime,
    "status": status,
    "managerUid": managerUid,
    "areaImageUrl": areaImageUrl,
    "address": address, // Dart list → jsonEncode will make it JSON array
  };

  if (newCourts != null && newCourts.isNotEmpty) {
    payload["newCourts"] = newCourts;
  }

  print("Sending PUT to $uri with payload:");
  print(jsonEncode(payload)); // ← debug: see exactly what is sent

  final res = await http.patch(
    uri,
    headers: {
      "Authorization": "Bearer $accessToken",
      "Content-Type": "application/json",
    },
    body: jsonEncode(payload),
  );

  if (res.statusCode != 200) {
    print("PUT failed: ${res.statusCode} - ${res.body}"); // ← debug
    throw Exception("Failed to update area: ${res.body}");
  }
}

class AddAreaDialog extends StatefulWidget {
  final Area? existingArea;

  const AddAreaDialog({super.key, this.existingArea});

  // Helper to show as bottom sheet
  // Change static show to return Future<bool?>
  static Future<bool?> show(BuildContext context, {Area? existingArea}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true, // ← very important
      backgroundColor: Colors.transparent, // ← allows us to paint behind
      barrierColor: Colors.black.withOpacity(0.5), // optional – nice dim
      builder: (context) => AddAreaDialog(existingArea: existingArea),
    );
  }

  @override
  State<AddAreaDialog> createState() => _AddAreaDialogState();
}

class _AddAreaDialogState extends State<AddAreaDialog> {
  bool _isAutoFilling = false;
  final _nameCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();
  List<dynamic> get allCourts => [..._loadedCourts, ..._newCourts];

  bool get hasCourts => allCourts.isNotEmpty;
  LatLng? _selectedLocation;
  TimeOfDay? _openingTime;
  TimeOfDay? _closingTime;
  File? _image;
  bool _uploading = false;
  String? _currentImageUrl;
  bool _loading = false;
  List<Court> _loadedCourts = [];
  List<TempCourt> _newCourts = [];

  Map<String, dynamic>? selectedRegion;
  Map<String, dynamic>? selectedProvince;
  Map<String, dynamic>? selectedCity;
  Map<String, dynamic>? selectedBarangay;

  List<Map<String, dynamic>> regions = [];
  List<Map<String, dynamic>> provinces = [];
  List<Map<String, dynamic>> cities = [];
  List<Map<String, dynamic>> barangays = [];

  List<String> get addressParts => [
        selectedRegion?['name'] ?? '',
        selectedProvince?['name'] ?? '',
        selectedCity?['name'] ?? '',
        selectedBarangay?['name'] ?? '',
        _streetCtrl.text.trim(),
      ];

  bool get _isAddressComplete =>
      selectedRegion != null &&
      selectedProvince != null &&
      selectedCity != null &&
      selectedBarangay != null &&
      _streetCtrl.text.trim().isNotEmpty;


  final _picker = ImagePicker();

  bool get _isEdit => widget.existingArea != null;

  Future<String?> _getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("admin_access");
  }

  Future<void> _editCourt(Court court) async {
    final token = await _getAccessToken();
    if (token == null || token.isEmpty) {
      _showError("Authentication error");
      return;
    }

    // Assuming showAddCourtDialog returns updated TempCourt or similar
    final updated = await showAddCourtDialog(
      context,
      existingCourt: court,
    );

    if (updated == null) return;

    try {
      final res = await http.patch(
        Uri.parse(
            "${dotenv.env['BACKEND_URL']}/api/manager/courts/${court.id}/"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "name": updated.name,
          "rate": updated.rate,
          "imageUrl": updated.imageUrl ?? court.imageUrl,
          // add other fields your backend accepts
        }),
      );

      if (res.statusCode == 200) {
        setState(() {
          final idx = _loadedCourts.indexWhere((c) => c.id == court.id);
          if (idx != -1) {
            // Merge old + new data
            final newData = {
              ...court.toJson(),
              "name": updated.name,
              "rate": updated.rate,
              "imageUrl": updated.imageUrl,
            };
            _loadedCourts[idx] = Court.fromJson(newData);
          }
        });
      } else {
        _showError("Failed to update court: ${res.body}");
      }
    } catch (e) {
      _showError("Error updating court");
    }
  }


  List<String> _getMissingFields() {
  final errors = <String>[];

  if (_nameCtrl.text.trim().isEmpty) {
    errors.add("• Area name is required");
  }

  if (_selectedLocation == null) {
    errors.add("• Location on map must be selected");
  }

  if (_openingTime == null) {
    errors.add("• Opening time is required");
  }

  if (_closingTime == null) {
    errors.add("• Closing time is required");
  }

  if (!_isAddressComplete) {
    errors.add("• Complete address (Region → Barangay + Street)");
  }

  // Image check – either existing URL or newly picked image
  final hasImage = _currentImageUrl != null || _image != null;
  if (!hasImage) {
    errors.add("• Area image is required");
  }

  // For new area: at least one court
  if (!_isEdit && !hasCourts) {
    errors.add("• At least one court must be added");
  }

  return errors;
}


  Future<void> _deleteCourt(String courtId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Court?"),
        content: const Text("This cannot be undone."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final token = await _getAccessToken();
    if (token == null) {
      _showError("No token");
      return;
    }

    try {
      final res = await http.delete(
        Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/courts/$courtId/"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (res.statusCode == 200 || res.statusCode == 204) {
        setState(() {
          _loadedCourts.removeWhere((c) => c.id == courtId);
        });
        _showError("Court deleted"); // or better success message
      } else {
        _showError("Delete failed: ${res.statusCode}");
      }
    } catch (e) {
      _showError("Error deleting court");
    }
  }

  // ─── Common Styles ─────────────────────────────────────

  static const _border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    borderSide: BorderSide(color: Colors.black26),
  );

  static const _focusedBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    borderSide: BorderSide(color: Colors.black, width: 2),
  );

  static const _inputPadding =
      EdgeInsets.symmetric(horizontal: 14, vertical: 12);

  static final _timeButtonStyle = OutlinedButton.styleFrom(
    side: const BorderSide(color: Colors.black26),
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12))),
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
    backgroundColor: Colors.grey[50],
    foregroundColor: Colors.black,
  );

  InputDecoration _inputDecoration({required String labelText}) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: const TextStyle(fontSize: 13, color: Colors.black54),
      floatingLabelStyle: const TextStyle(fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      filled: true,
      fillColor: Colors.grey[50],
      border: _border,
      enabledBorder: _border,
      focusedBorder: _focusedBorder,
    );
  }

  @override
  void initState() {
    super.initState();
    PSGCService.getRegions().then((data) {
      setState(() {
        regions = data;
        _preFillAddressInEditMode();
      });
    });

    if (_isEdit) {
      final area = widget.existingArea!;

      _nameCtrl.text = area.name;
      _selectedLocation = LatLng(area.latitude, area.longitude);
      _openingTime = _parseTime(area.openingTime);
      _closingTime = _parseTime(area.closingTime);
      _currentImageUrl = area.areaImageUrl;
      _loadExistingCourts();
    }
  }

  // In _loadExistingCourts
  Future<void> _loadExistingCourts() async {
    if (!_isEdit) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString("admin_access");

      if (token == null || token.isEmpty) {
        _showError("No authentication token found");
        return;
      }

      print("Using token (first 20 chars): ${token.substring(0, 20)}...");

      final uri = Uri.parse(
          "${dotenv.env['BACKEND_URL']}/api/manager/courts/?areaId=${widget.existingArea!.id}");
      final res = await http.get(
        uri,
        headers: {"Authorization": "Bearer $token"},
      );

      print("Courts response status: ${res.statusCode}");
      print("Courts response body: ${res.body}");

      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        setState(() {
          _loadedCourts = data.map((json) => Court.fromJson(json)).toList();
        });
      } else {
        _showError("Failed to load courts: ${res.statusCode} - ${res.body}");
      }
    } catch (e) {
      print("Load courts error: $e");
      _showError("Failed to load existing courts");
    }
  }

  Future<void> _toggleCourtStatus(String courtId, bool isAvailable) async {
    final newStatus = isAvailable ? "available" : "unavailable";

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("admin_access")!;

      final uri = Uri.parse(
          "${dotenv.env['BACKEND_URL']}/api/manager/courts/$courtId/status/");
      final res = await http.patch(
        uri,
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"status": newStatus}),
      );

      if (res.statusCode != 200) throw Exception("Failed to update status");

      // Update local state optimistically
      setState(() {
        final court = _loadedCourts.firstWhere((c) => c.id == courtId);
        court.status = newStatus;
      });
    } catch (e) {
      _showError("Failed to update court status");
      // You can revert UI here if you want
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _streetCtrl.dispose();
    super.dispose();
  }

  TimeOfDay? _parseTime(String time) {
    if (time.isEmpty) return null;
    final parts = time.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatTime24(TimeOfDay time) =>
      "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";

  String _formatDisplayTime(TimeOfDay time) {
    final hour = time.hour == 0
        ? 12
        : time.hour > 12
            ? time.hour - 12
            : time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return "$hour:$minute $period";
  }

  Future<String> _uploadToSupabase(File image) async {
    final supabase = Supabase.instance.client;

    final filePath = 'courts/${DateTime.now().millisecondsSinceEpoch}.jpg';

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

  Future<void> _pickImage() async {
    final picker = ImagePicker();

    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (picked == null) return;

    final file = File(picked.path);

    setState(() {
      _image = file;
      _uploading = true;
    });

    try {
      final imageUrl = await _uploadToSupabase(file);

      setState(() {
        _currentImageUrl = imageUrl;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image upload failed')),
      );
    } finally {
      setState(() {
        _uploading = false;
      });
    }
  }

  String _buildStreet(Map<String, String> addr) {
    final parts = [
      addr['house'] ?? '',
      addr['street'] ?? '',
    ];
    return parts.where((e) => e.trim().isNotEmpty).join(', ');
  }

  String arabicToRoman(int number) {
    if (number < 1 || number > 18) return ''; // Regions go up to XVIII max
    const romans = [
      'i',
      'ii',
      'iii',
      'iv',
      'v',
      'vi',
      'vii',
      'viii',
      'ix',
      'x',
      'xi',
      'xii',
      'xiii',
      'xiv',
      'xv',
      'xvi',
      'xvii',
      'xviii'
    ];
    return romans[number - 1];
  }

  Future<void> _autoFillAddressFromMap(Map<String, String> addr) async {
    setState(() => _isAutoFilling = true);

    try {
      if (regions.isEmpty) {
        regions = await PSGCService.getRegions();
      }

      String norm(String? s) => (s ?? '')
          .toLowerCase()
          .replaceAll('region', '')
          .replaceAll('province', '')
          .replaceAll('city', '')
          .replaceAll('municipality', '')
          .replaceAll('barangay', '')
          .trim();

      var nomRegion = norm(addr['region']);
      final lowerRegion = addr['region']?.toLowerCase() ?? '';

      // Special cases for known mismatches
      if (lowerRegion.contains('metro manila')) {
        nomRegion = norm('National Capital Region (NCR)');
      }

      // Detect and convert "Region X" where X is Arabic numeral to Roman
      final reg = RegExp(r'region\s*(\d+)');
      final match = reg.firstMatch(lowerRegion);
      if (match != null) {
        final numStr = match.group(1);
        final num = int.tryParse(numStr ?? '');
        if (num != null) {
          nomRegion = arabicToRoman(num);
        }
      }

      final nomProvince = norm(addr['province']);
      final nomCity = norm(addr['city']);
      final nomBarangay = norm(addr['barangay']);

      // STREET — always fill
      _streetCtrl.text = _buildStreet(addr);

      /// ───── REGION ─────
      try {
        selectedRegion = regions.firstWhere(
          (r) =>
              norm(r['name']).contains(nomRegion) ||
              nomRegion.contains(norm(r['name'])),
        );
      } catch (_) {
        selectedRegion = null;
        return;
      }

      provinces = await PSGCService.getProvinces(selectedRegion!['code']);
      setState(() {});

      /// ───── PROVINCE ─────
      try {
        selectedProvince = provinces.firstWhere(
          (p) =>
              norm(p['name']).contains(nomProvince) ||
              nomProvince.contains(norm(p['name'])),
        );
      } catch (_) {
        selectedProvince = null;
        return;
      }

      cities =
          await PSGCService.getCitiesMunicipalities(selectedProvince!['code']);
      setState(() {});

      /// ───── CITY ─────
      try {
        selectedCity = cities.firstWhere(
          (c) =>
              norm(c['name']).contains(nomCity) ||
              nomCity.contains(norm(c['name'])),
        );
      } catch (_) {
        selectedCity = null;
        return;
      }

      barangays = await PSGCService.getBarangays(selectedCity!['code']);
      setState(() {});

      /// ───── BARANGAY ─────
      try {
        selectedBarangay = barangays.firstWhere(
          (b) =>
              norm(b['name']).contains(nomBarangay) ||
              nomBarangay.contains(norm(b['name'])),
        );
      } catch (_) {
        selectedBarangay = null;
      }

      setState(() {});
    } catch (e) {
      debugPrint("Auto-fill failed: $e");
    } finally {
      if (mounted) setState(() => _isAutoFilling = false);
    }
  }

  Future<void> _selectLocation() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const AreaSelector()),
    );

    if (result != null && result['location'] != null) {
      setState(() {
        _selectedLocation = result['location'] as LatLng?;
      });

      final addressMap = (result['addressMap'] as Map?)?.cast<String, String>();

      if (addressMap != null && addressMap.isNotEmpty) {
        await _autoFillAddressFromMap(addressMap);
      } else {
        final fullAddr = (result['fullAddress'] as String?)?.trim() ?? '';
        if (fullAddr.isNotEmpty) {
          setState(() {
            _streetCtrl.text = fullAddr;
          });
        }
      }
    }
  }

  Future<void> _pickTime(bool isOpening) async {
    final initial = isOpening
        ? (_openingTime ?? const TimeOfDay(hour: 8, minute: 0))
        : (_closingTime ?? const TimeOfDay(hour: 17, minute: 0));

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() => isOpening ? _openingTime = picked : _closingTime = picked);
    }
  }

  Future<void> _preFillAddressInEditMode() async {
    if (!_isEdit) return;

    // We need the address array from the existing area
    // Assuming your Area model has List<String> address field
    final address = widget.existingArea!.address;

    if (address == null || address.length != 5) return;

    final [regionName, provinceName, cityName, barangayName, street] = address;

    try {
      // 1. Load regions
      if (regions.isEmpty) {
        regions = await PSGCService.getRegions();
      }

      final region = regions.firstWhere(
        (r) =>
            r['name'].toString().trim().toLowerCase() ==
            regionName.trim().toLowerCase(),
        orElse: () => <String, dynamic>{},
      );

      if (region.isNotEmpty) {
        setState(() => selectedRegion = region);

        // 2. Load provinces
        provinces = await PSGCService.getProvinces(region['code']);

        final province = provinces.firstWhere(
          (p) =>
              p['name'].toString().trim().toLowerCase() ==
              provinceName.trim().toLowerCase(),
          orElse: () => <String, dynamic>{},
        );

        if (province.isNotEmpty) {
          setState(() => selectedProvince = province);

          // 3. Load cities
          cities = await PSGCService.getCitiesMunicipalities(province['code']);

          final city = cities.firstWhere(
            (c) =>
                c['name'].toString().trim().toLowerCase() ==
                cityName.trim().toLowerCase(),
            orElse: () => <String, dynamic>{},
          );

          if (city.isNotEmpty) {
            setState(() => selectedCity = city);

            // 4. Load barangays
            barangays = await PSGCService.getBarangays(city['code']);

            final barangay = barangays.firstWhere(
              (b) =>
                  b['name'].toString().trim().toLowerCase() ==
                  barangayName.trim().toLowerCase(),
              orElse: () => <String, dynamic>{},
            );

            if (barangay.isNotEmpty) {
              setState(() => selectedBarangay = barangay);
            }
          }
        }
      }

      // 5. Street
      _streetCtrl.text = street.trim();
    } catch (e) {
      debugPrint("Failed to prefill address: $e");
      _showError("Could not load previous address");
    }
  }

  Future<void> _save()   async {
    final missing = _getMissingFields();

  if (missing.isNotEmpty) {
    final message = missing.length == 1
        ? missing.first
        : "Please complete the following:\n${missing.join("\n")}";

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.red[700],
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
    return;
  }

  // ── All fields are valid ── proceed with save
  setState(() => _loading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final managerUid = prefs.getString("manager_uid")!;
      final accessToken = prefs.getString("admin_access")!;

      final status = _isEdit ? widget.existingArea!.status : "inactive";
      final addressList = addressParts;

      final payload = {
        "name": _nameCtrl.text.trim(),
        "latitude": _selectedLocation!.latitude.toString(),
        "longitude": _selectedLocation!.longitude.toString(),
        "openingTime": _formatTime24(_openingTime!),
        "closingTime": _formatTime24(_closingTime!),
        "status": status,
        "managerUid": managerUid,
        "areaImageUrl": _currentImageUrl ?? "",
        "address": addressList,
      };

      if (_isEdit) {
        // Remove newCourts from payload
        await updateAreaApi(
          id: widget.existingArea!.id,
          name: payload["name"] as String,
          latitude: double.parse(payload["latitude"] as String),
          longitude: double.parse(payload["longitude"] as String),
          openingTime: payload["openingTime"] as String,
          closingTime: payload["closingTime"] as String,
          status: payload["status"] as String,
          managerUid: managerUid,
          areaImageUrl: payload["areaImageUrl"] as String,
          accessToken: accessToken,
          address: addressList,
          // Do NOT pass newCourts here anymore
        );

        // Add new courts one by one (same as create mode)
        for (var court in _newCourts) {
          final courtRes = await http.post(
            Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/courts/create/"),
            headers: {
              "Authorization": "Bearer $accessToken",
              "Content-Type": "application/json",
            },
            body: jsonEncode({
              "name": court.name,
              "rate": court.rate,
              "areaId": widget.existingArea!.id,
              "managerUid": managerUid,
              "imageUrl": court.imageUrl ?? "",
            }),
          );

          if (courtRes.statusCode ~/ 100 != 2) {
            print("Failed to add court: ${courtRes.body}");
            _showError("Failed to add court: ${court.name}");
            // You can continue or break depending on your needs
          }
        }

        setState(() => _newCourts.clear());
        await _loadExistingCourts(); // Refresh list to show newly added courts
      } else {
        // Create new area (no change)
        final areaId = await createAreaApi(
          name: payload["name"] as String,
          latitude: double.parse(payload["latitude"] as String),
          longitude: double.parse(payload["longitude"] as String),
          openingTime: payload["openingTime"] as String,
          closingTime: payload["closingTime"] as String,
          managerUid: managerUid,
          areaImageUrl: payload["areaImageUrl"] as String,
          accessToken: accessToken,
          address: addressList,
        );

        // Add courts for new area (still separate, or merge later if backend supports)
        for (var court in _newCourts) {
          final courtRes = await http.post(
            Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/courts/create/"),
            headers: {
              "Authorization": "Bearer $accessToken",
              "Content-Type": "application/json",
            },
            body: jsonEncode({
              "name": court.name,
              "rate": court.rate,
              "areaId": areaId,
              "managerUid": managerUid,
              "imageUrl": court.imageUrl,
            }),
          );

          if (courtRes.statusCode != 201) {
            throw Exception(
                "Failed to add court: ${court.name} - ${courtRes.body}");
          }
        }
        setState(() => _newCourts.clear());
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _showError("Failed to save: ${e.toString().split('\n').first}");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red[700],
      ),
    );
  }

  Widget _buildHeaderImage() {
    const double imageHeight = 260;

    return SizedBox(
      height: imageHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_image != null)
            Image.file(_image!, fit: BoxFit.cover)
          else if (_currentImageUrl != null)
            Hero(
              tag: 'area_${widget.existingArea!.id}_image',
              child: Image.network(_currentImageUrl!, fit: BoxFit.cover),
            )
          else
            Container(
              color: Colors.grey[300],
              child: const Icon(Icons.image, size: 80, color: Colors.white70),
            ),

          // Gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.35),
                  Colors.transparent,
                  Colors.black.withOpacity(0.4),
                ],
                stops: const [0.0, 0.6, 1.0],
              ),
            ),
          ),

          // Camera / edit button
          Positioned(
            top: 48,
            right: 20,
            child: GestureDetector(
              onTap: _uploading ? null : _pickImage,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.65),
                  shape: BoxShape.circle,
                ),
                child: _uploading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 3),
                      )
                    : const Icon(Icons.camera_alt,
                        color: Colors.white, size: 24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    List<Map<String, dynamic>> items,
    Map<String, dynamic>? value,
    Future<void> Function(Map<String, dynamic>?)? onChanged,
  ) {
    return DropdownButtonFormField<Map<String, dynamic>>(
      value: value,
      isDense: true,
      items: items
          .map((item) => DropdownMenuItem(
                value: item,
                child: Text(item['name'],
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: onChanged,
      decoration: _inputDecoration(labelText: label).copyWith(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildTimeButton(
      {required String label, required VoidCallback onTap}) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 54),
        side: BorderSide.none,
        backgroundColor: Colors.grey[100],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        foregroundColor: Colors.black87,
      ),
      child: Text(label, style: const TextStyle(fontSize: 16)),
    );
  }

  Widget _buildEmptyStateCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: const Column(
        children: [
          Icon(Icons.sports_tennis_outlined, size: 48, color: Colors.grey),
          SizedBox(height: 12),
          Text("No courts added yet",
              style: TextStyle(color: Colors.grey, fontSize: 15)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const double imageHeight = 300.0;
    const double overlap = 100.0;

    return SizedBox.expand(
        // ← fills the full bottom sheet space
        child: Stack(
      fit: StackFit.expand,
      children: [
        // 1. Image pinned at the very top of the screen (no gap)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: imageHeight,
          child: _buildHeaderImage(),
        ),

        // 2. Scrollable content starts overlapping the image
        Positioned.fill(
            top: imageHeight - overlap,
            child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 20,
                      offset: const Offset(0, -8),
                    ),
                  ],
                ),
                child: Column(children: [
                  // Optional drag handle – looks native
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey[350],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),

                  // The scrollable part
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        //  mainAxisAlignment: MainAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Area Image
                          Center(
                            child: const Text("Add New Business Location",
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 20,
                                    color: Colors.black87)),
                          ),

                          const SizedBox(height: 16),

                          // Area Name
                          TextField(
                            controller: _nameCtrl,
                            decoration:
                                _inputDecoration(labelText: "Area Name"),
                          ),
                         
  const SizedBox(height: 25),
                          // Location
                          Center(
  child: OutlinedButton.icon(
    onPressed: _selectLocation,
    icon: Icon(
      Icons.location_on_outlined,
      size: 20,
      color: _selectedLocation == null 
          ? Colors.grey.shade700 
          : Colors.blue.shade700, // changes color when selected
    ),
    label: Text(
      _selectedLocation == null
          ? "Click to Select Location"
          : "Location selected",
      style: TextStyle(
        fontWeight: _selectedLocation == null ? FontWeight.w800 : FontWeight.w400,
        color: _selectedLocation == null 
            ? Colors.grey.shade800 
            : Colors.blue.shade800,
      ),
    ),
    style: OutlinedButton.styleFrom(
      // ── Main styling ──
      backgroundColor: _selectedLocation == null 
          ? Colors.grey.shade50 
          : Colors.blue.shade50,           // light blue tint when selected
      foregroundColor: Colors.black87,
      elevation: _selectedLocation == null ? 1 : 2, // subtle shadow
      shadowColor: Colors.black.withOpacity(0.08),
      
      // Border & shape
      side: BorderSide(
        color: _selectedLocation == null 
            ? Colors.grey.shade300 
            : Colors.blue.shade300,
        width: 1.2,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16), // softer corners
      ),
      
      // Padding & size
      padding: const EdgeInsets.symmetric(
        vertical: 14,
        horizontal: 20, // a bit wider
      ),
      
      // Tap feedback
      minimumSize: const Size(240, 54), // better touch target
    ).copyWith(
      // Better pressed / hovered states
      overlayColor: WidgetStateProperty.all(
        Colors.blue.withOpacity(0.12),
      ),
      elevation: WidgetStateProperty.resolveWith<double?>((states) {
        if (states.contains(WidgetState.pressed)) return 0;
        if (states.contains(WidgetState.hovered)) return 4;
        return _selectedLocation == null ? 1 : 2;
      }),
    ),
  ),
),
                           const SizedBox(height: 20),
                          Center(
                            child: const Text("Address Details (Enter Manually, for accuracy)",
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87)),
                          ),
                          if (_isAutoFilling)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 20),
                              child: Row(
                                children: const [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.5),
                                  ),
                                  SizedBox(width: 12),
                                  Text(
                                    "Auto-filling address from map...",
                                    style: TextStyle(
                                        color: Colors.blueGrey, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),

                          const SizedBox(height: 8),

                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<
                                    Map<String, dynamic>>(
                                  isExpanded: true,
                                  isDense: true, // NEW: Makes field compact
                                  menuMaxHeight:
                                      200, // NEW: Limits dropdown height
                                  value: selectedRegion,
                                  selectedItemBuilder: (BuildContext context) {
                                    return regions.map<Widget>(
                                        (Map<String, dynamic> item) {
                                      String display = item['name'];
                                      if (display.length > 28) {
                                        display =
                                            display.substring(0, 25) + '...';
                                      }
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                            left: 8,
                                            right: 32), // space for arrow
                                        child: Text(
                                          display,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      );
                                    }).toList();
                                  },
                                  items: regions
                                      .map((r) => DropdownMenuItem(
                                            value: r,
                                            child: Text(r['name'],
                                                overflow: TextOverflow.ellipsis,
                                                maxLines:
                                                    1), // NEW: Truncates long text
                                          ))
                                      .toList(),
                                  onChanged: (val) async {
                                    if (val == null) return;

                                    setState(() {
                                      selectedRegion = val;
                                      selectedProvince = null;
                                      selectedCity = null;
                                      selectedBarangay = null;
                                      provinces = [];
                                      cities = [];
                                      barangays = [];
                                    });

                                    provinces = await PSGCService.getProvinces(
                                        val['code']);

                                    setState(() {});
                                  },

                                  decoration:
                                      _inputDecoration(labelText: "Region"),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonFormField<
                                    Map<String, dynamic>>(
                                  isDense: true,
                                  isExpanded: true,
                                  menuMaxHeight: 200,
                                  value: selectedProvince,
                                  selectedItemBuilder: (BuildContext context) {
                                    return provinces.map<Widget>(
                                        (Map<String, dynamic> item) {
                                      String display = item['name'];
                                      if (display.length > 28) {
                                        display =
                                            display.substring(0, 25) + '...';
                                      }
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                            left: 8,
                                            right: 32), // space for arrow
                                        child: Text(
                                          display,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      );
                                    }).toList();
                                  },
                                  items: provinces
                                      .map((p) => DropdownMenuItem(
                                            value: p,
                                            child: Text(p['name'],
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 1),
                                          ))
                                      .toList(),
                                  onChanged: (val) async {
                                    if (val == null) return;
                                    setState(() {
                                      selectedProvince = val;
                                      selectedCity = null;
                                      selectedBarangay = null;
                                      cities = [];
                                      barangays = [];
                                    });
                                    cities = await PSGCService
                                        .getCitiesMunicipalities(val['code']);
                                    setState(() {});
                                  },
                                  decoration:
                                      _inputDecoration(labelText: "Province"),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // City + Barangay
                          Row(
                            children: [
                              /// CITY
                              Expanded(
                                child: DropdownButtonFormField<
                                    Map<String, dynamic>>(
                                  isDense: true,
                                  isExpanded: true,
                                  menuMaxHeight: 200,
                                  selectedItemBuilder: (BuildContext context) {
                                    return cities.map<Widget>(
                                        (Map<String, dynamic> item) {
                                      String display = item['name'];
                                      if (display.length > 28) {
                                        display =
                                            display.substring(0, 25) + '...';
                                      }
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                            left: 8,
                                            right: 32), // space for arrow
                                        child: Text(
                                          display,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      );
                                    }).toList();
                                  },
                                  value: cities.any((c) =>
                                          c['code'] == selectedCity?['code'])
                                      ? selectedCity
                                      : null,
                                  items: cities
                                      .map((c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(
                                              c['name'],
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 1,
                                            ),
                                          ))
                                      .toList(),
                                  onChanged: (val) async {
                                    if (val == null) return;

                                    setState(() {
                                      selectedCity = val;
                                      selectedBarangay = null;
                                      barangays = [];
                                    });

                                    barangays = await PSGCService.getBarangays(
                                        val['code']);

                                    setState(() {});
                                  },
                                  decoration: _inputDecoration(
                                      labelText: "City / Municipality"),
                                ),
                              ),

                              const SizedBox(width: 12),

                              /// BARANGAY
                              Expanded(
                                child: DropdownButtonFormField<
                                    Map<String, dynamic>>(
                                  isDense: true,
                                  isExpanded: true,
                                  menuMaxHeight: 200,
                                  selectedItemBuilder: (BuildContext context) {
                                    return barangays.map<Widget>(
                                        (Map<String, dynamic> item) {
                                      String display = item['name'];
                                      if (display.length > 28) {
                                        display =
                                            display.substring(0, 25) + '...';
                                      }
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                            left: 8,
                                            right: 32), // space for arrow
                                        child: Text(
                                          display,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      );
                                    }).toList();
                                  },
                                  value: barangays.any((b) =>
                                          b['code'] ==
                                          selectedBarangay?['code'])
                                      ? selectedBarangay
                                      : null,
                                  items: barangays
                                      .map((b) => DropdownMenuItem(
                                            value: b,
                                            child: Text(
                                              b['name'],
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 1,
                                            ),
                                          ))
                                      .toList(),
                                  onChanged: (val) {
                                    setState(() {
                                      selectedBarangay = val;
                                    });
                                  },
                                  decoration:
                                      _inputDecoration(labelText: "Barangay"),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Street
                          TextFormField(
                            controller: _streetCtrl,
                            maxLines: 2,
                            minLines: 1,
                            decoration: _inputDecoration(
                                labelText:
                                    "Street / Building / Landmark / Full address"),
                          ),
                          const SizedBox(height: 20),

                          // Operating Hours
                          Center(child: const Text("Operating Hours",
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87)),),
                          
                          const SizedBox(height: 8),

                          Center(child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OutlinedButton(
                                onPressed: () => _pickTime(true),
                                style: _timeButtonStyle,
                                child: Text(
                                  _openingTime == null
                                      ? "Opening"
                                      : _formatDisplayTime(_openingTime!),
                                  style: TextStyle(fontSize: 20),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(child: Icon(Icons.arrow_forward)),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () => _pickTime(false),
                                style: _timeButtonStyle,
                                child: Text(
                                  _closingTime == null
                                      ? "Closing"
                                      : _formatDisplayTime(_closingTime!),
                                  style: TextStyle(fontSize: 20),
                                ),
                              ),
                            ],
                          ),),
                          

                          const SizedBox(height: 24),

                          // Courts
                          // Courts
                          Center(child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Center(child:  OutlinedButton.icon(
                                onPressed: () async {
                                  final newCourt =
                                      await showAddCourtDialog(context);
                                  if (newCourt != null) {
                                    setState(() => _newCourts.add(newCourt));
                                  }
                                },
                                icon: const Icon(Icons.add, size: 20),
                                label: const Text("Add Court",
                                    style: TextStyle(fontSize: 14)),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.black),
                                  foregroundColor: Colors.black,
                                  shape: const RoundedRectangleBorder(
                                      borderRadius: BorderRadius.all(
                                          Radius.circular(12))),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                ),
                              ),),
                             
                              
                            ],
                          ),),
                          
                          const SizedBox(height: 8),
                          const Divider(height: 1, color: Colors.black12),
                          const SizedBox(height: 8),

                          if (!hasCourts)
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.black12),
                                color: Colors.grey[50],
                              ),
                              child: const Center(
                                child: Text("No courts added yet",
                                    style: TextStyle(color: Colors.black54)),
                              ),
                            )
                          else
                            Column(
                              children: allCourts.asMap().entries.map((entry) {
                                final index = entry.key;
                                final court = entry.value;

                                final isExisting = court is Court;
                                final courtId =
                                    isExisting ? (court as Court).id : null;
                                final name = isExisting
                                    ? (court as Court).name
                                    : (court as TempCourt).name;
                                final rate = isExisting
                                    ? (court as Court).rate
                                    : (court as TempCourt).rate;
                                final status = isExisting
                                    ? (court as Court).status
                                    : "available";

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Card(
                                    elevation: 0,
                                    color: Colors.grey[50],
                                    shape: const RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.all(Radius.circular(12)),
                                      side: BorderSide(color: Colors.black12),
                                    ),
                                    child: ListTile(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 6),
                                      title: Text(
                                        name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14),
                                      ),
                                      subtitle: Text(
                                        "₱${rate.toStringAsFixed(2)} / hr",
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            status == "available"
                                                ? "Available"
                                                : "Unavailable",
                                            style: TextStyle(
                                              color: status == "available"
                                                  ? Colors.green[700]
                                                  : Colors.red[700],
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          if (isExisting)
                                            Switch(
                                              value: status == "available",
                                              activeColor: Colors.green,
                                              onChanged: _loading
                                                  ? null
                                                  : (value) =>
                                                      _toggleCourtStatus(
                                                          courtId!, value),
                                            ),
                                          IconButton(
                                            icon: const Icon(
                                                Icons.delete_outline,
                                                size: 20,
                                                color: Colors.red),
                                            onPressed: () {
                                              setState(() {
                                                if (isExisting) {
                                                  _loadedCourts.removeAt(index);
                                                } else {
                                                  _newCourts.removeAt(index -
                                                      _loadedCourts.length);
                                                }
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),

                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 0, vertical: 5),
                            child: SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _loading || _getMissingFields().isNotEmpty ? null : _save,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                  elevation: 0,
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 3,
                                        ),
                                      )
                                    : const Text("Save",
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ])))
      ],
    ));
  }
}
