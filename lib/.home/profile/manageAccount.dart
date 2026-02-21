import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../auth/changePassword.dart';
import 'gcashQRCode.dart';
class ManageAccount extends StatefulWidget {
  const ManageAccount({super.key});

  @override
  State<ManageAccount> createState() => _ManageAccountState();
}

class _ManageAccountState extends State<ManageAccount> {
  final _formKey = GlobalKey<FormState>();

  // Theme Colors
  final Color primaryBlue = const Color(0xFF1976D2);
  final Color secondaryBlue = const Color(0xFFE3F2FD);

  final usernameController = TextEditingController();
  final fullNameController = TextEditingController();
  //final emailController = TextEditingController();
  final phoneController = TextEditingController();

  bool isLoading = true;
  bool isSaving = false;
  late final String baseUrl;

  @override
  void initState() {
    super.initState();
    baseUrl = "${dotenv.env['BACKEND_URL']}/api/manager/manage_account/";
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("admin_access");

      final response = await http.get(
        Uri.parse(baseUrl),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          usernameController.text = data["username"] ?? "";
          fullNameController.text = data["fullName"] ?? "";
          //emailController.text = data["email"] ?? "";
          phoneController.text = data["phoneNumber"] ?? "";
        });
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSaving = true);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");
    final names = fullNameController.text.trim().split(" ");
    final firstName = names.isNotEmpty ? names.first : "";
    final lastName = names.length > 1 ? names.sublist(1).join(" ") : "";

    try {
      final response = await http.patch(
        Uri.parse(baseUrl),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "username": usernameController.text,
          "firstName": firstName,
          "lastName": lastName,
          "phoneNumber": phoneController.text,
        }),

      );

      if (response.statusCode == 200) {
        _showSnackBar("Profile updated successfully", Colors.green);
      } else {
        _showSnackBar("Update failed", Colors.redAccent);
      }
    } catch (e) {
      _showSnackBar("A connection error occurred", Colors.redAccent);
    } finally {
      setState(() => isSaving = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  InputDecoration _inputStyle(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: primaryBlue),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.blue.shade100),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primaryBlue, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: primaryBlue)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Manage Account",
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: primaryBlue,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Profile Header Circle
              Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: secondaryBlue,
                  child: Icon(Icons.person, size: 50, color: primaryBlue),
                ),
              ),
              // const SizedBox(height: 32),

              // TextFormField(
              //   controller: usernameController,
              //   decoration: _inputStyle("Username", Icons.alternate_email),
              // ),
              const SizedBox(height: 16),
              TextFormField(
                controller: fullNameController,
                decoration: _inputStyle("Full Name", Icons.person_outline),
              ),
              // const SizedBox(height: 16),
              // TextFormField(
              //   controller: emailController,
              //   decoration: _inputStyle("Email Address", Icons.email_outlined),
              //   keyboardType: TextInputType.emailAddress,
              // ),
              const SizedBox(height: 16),
              TextFormField(
                controller: phoneController,
                decoration: _inputStyle("GCash Number", Icons.phone_android),
                keyboardType: TextInputType.phone,
              ),

              const SizedBox(height: 10),


              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ManagerAccountScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.lightBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                
                child: isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text("Add QR Code",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),


 const SizedBox(height: 25),

              ElevatedButton(
                onPressed: isSaving ? null : updateProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                child: isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text("Save Changes",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
