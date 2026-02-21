import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'addingEquipment.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class AreaEquipmentParentPage extends StatefulWidget {
  const AreaEquipmentParentPage({super.key});

  @override
  State<AreaEquipmentParentPage> createState() => _AreaEquipmentParentPageState();
}

class _AreaEquipmentParentPageState extends State<AreaEquipmentParentPage> {
  List areas = [];
  Map<dynamic, int> equipmentCounts = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchAreas();
  }

  Future<void> fetchAreas() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");

    if (token == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final response = await http.get(
        Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/areas/"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        areas = jsonDecode(response.body);
        // Optimized: Fetch all counts simultaneously
        await Future.wait(areas.map((area) => fetchSingleAreaCount(token, area["id"])));
      }
    } catch (e) {
      debugPrint("Error: $e");
    }

    if (mounted) setState(() => isLoading = false);
  }

  Future<void> fetchSingleAreaCount(String token, dynamic areaId) async {
    final response = await http.get(
      Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/areas/$areaId/equipments/"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (response.statusCode == 200) {
      List eq = jsonDecode(response.body);
      equipmentCounts[areaId] = eq.length;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Define a "lowkey" blue color palette
    const Color softBlue = Color(0xFFE3F2FD);
    const Color deepSoftBlue = Color(0xFF5C7B9B);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: false,
        title: const Text(
          "Area Management",
          style: TextStyle(color: Color(0xFF2C3E50), fontWeight: FontWeight.w700, fontSize: 20),
        ),
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: deepSoftBlue))
          : areas.isEmpty
          ? const Center(child: Text("No areas found", style: TextStyle(color: Colors.grey)))
          : ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: areas.length,
        itemBuilder: (context, index) {
          final area = areas[index];
          final count = equipmentCounts[area["id"]] ?? 0;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: softBlue.withOpacity(0.3), // Very subtle blue tint
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: softBlue),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              title: Text(
                area["name"],
                style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF2C3E50)),
              ),
              subtitle: Text(
                "$count Equipment Configured",
                style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 13),
              ),
              trailing: TextButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AreaEquipmentPage(areaId: area["id"])),
                  );
                  setState(() => isLoading = true);
                  fetchAreas();
                },
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: deepSoftBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: softBlue),
                  ),
                ),
                child: const Text("Manage", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          );
        },
      ),
    );
  }
}