import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AreaEquipmentPage extends StatefulWidget {
  final String areaId;

  const AreaEquipmentPage({
    super.key,
    required this.areaId,
  });

  @override
  State<AreaEquipmentPage> createState() => _AreaEquipmentPageState();
}

class _AreaEquipmentPageState extends State<AreaEquipmentPage> {
  List equipments = [];
  bool isLoading = true;

  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController priceCtrl = TextEditingController();
  final TextEditingController qtyCtrl = TextEditingController();

  // Lowkey Blue Palette
  final Color softBlue = const Color(0xFFE3F2FD);
  final Color deepSoftBlue = const Color(0xFF5C7B9B);
  final Color textDark = const Color(0xFF2C3E50);

  @override
  void initState() {
    super.initState();
    fetchEquipments();
  }

  Future<void> fetchEquipments() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");
    final baseUrl = dotenv.env['BACKEND_URL'];

    if (token == null || baseUrl == null) return;

    final response = await http.get(
      Uri.parse("$baseUrl/api/manager/areas/${widget.areaId}/equipments/"),
      headers: {"Authorization": "Bearer $token"},
    );

    if (response.statusCode == 200) {
      setState(() {
        equipments = jsonDecode(response.body);
        isLoading = false;
      });
    }
  }

  Future<void> addEquipment() async {
    if (nameCtrl.text.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");
    final baseUrl = dotenv.env['BACKEND_URL'];

    if (token == null || baseUrl == null) return;

    await http.post(
      Uri.parse("$baseUrl/api/manager/areas/${widget.areaId}/equipments/add/"),
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "name": nameCtrl.text,
        "price": priceCtrl.text,
        "quantity": qtyCtrl.text,
      }),
    );

    nameCtrl.clear();
    priceCtrl.clear();
    qtyCtrl.clear();
    fetchEquipments();
  }

  InputDecoration _inputStyle(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: deepSoftBlue, fontSize: 14),
      filled: true,
      fillColor: softBlue.withOpacity(0.2),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: softBlue),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: softBlue),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: const BackButton(color: Colors.black87),
        title: Text("Equipment Details",
            style: TextStyle(color: textDark, fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Current Inventory",
                style: TextStyle(fontSize: 14, color: deepSoftBlue, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            const SizedBox(height: 12),

            Expanded(
              child: isLoading
                  ? Center(child: CircularProgressIndicator(color: deepSoftBlue, strokeWidth: 2))
                  : ListView.separated(
                itemCount: equipments.length,
                separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF0F0F0)),
                itemBuilder: (context, index) {
                  final eq = equipments[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(eq["name"], style: TextStyle(fontWeight: FontWeight.w600, color: textDark)),
                    subtitle: Text("₱${eq["price"]} • Quantity: ${eq["quantity"]}",
                        style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 13)),
                    trailing: Icon(Icons.inventory_2_outlined, color: softBlue, size: 20),
                  );
                },
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Divider(color: Color(0xFFF0F0F0)),
            ),

            Text("Add New Item",
                style: TextStyle(fontSize: 14, color: deepSoftBlue, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            const SizedBox(height: 16),

            TextField(controller: nameCtrl, decoration: _inputStyle("Equipment Name")),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: TextField(controller: priceCtrl, decoration: _inputStyle("Price"), keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: qtyCtrl, decoration: _inputStyle("Qty"), keyboardType: TextInputType.number)),
              ],
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: addEquipment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: deepSoftBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text("Register Equipment", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}