import 'dart:convert';
import 'package:day16_shopping/notification/registerFCMtoken.dart';
import 'package:day16_shopping/notification/setupSMSFIrebase.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
Future<Map<String, dynamic>> login({
  required String username,
  required String password,
}) async {
  if (username.isEmpty || password.isEmpty) {
    return {
      "success": false,
      "message": "Username and password required",
    };
  }

  final backendUrl = dotenv.env['BACKEND_URL'];
  print("🔍 BACKEND_URL = $backendUrl");

  final url = Uri.parse("$backendUrl/api/manager/login/");
  final payload = {
    "username": username.trim(),
    "password": password.trim(),
  };

  print("📡 LOGIN URL: $url");
  print("📤 PAYLOAD: $payload");

  try {
    final res = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: jsonEncode(payload),
    );

    print("📥 STATUS CODE: ${res.statusCode}");
    print("📥 RAW RESPONSE: ${res.body}");

    final data = jsonDecode(res.body);

    if (res.statusCode == 200) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("manager_uid", data["managerUid"]);
      await prefs.setString("admin_access", data["access"]);
      await prefs.setString("admin_refresh", data["refresh"]);
      await prefs.setString("admin_username", data["user"]["username"]);
     

      await prefs.setBool(
        "is_superuser",
        data["user"]["is_superuser"] ?? false,
      );

      print("✅ LOGIN SUCCESS");

       await setupNotifications();
      await registerFcmToken(); // 👈 ADD THIS


      return {
        "success": true,
        "user": data["user"],
      };
    } else {
      print("❌ LOGIN FAILED: ${data["error"]}");

      return {
        "success": false,
        "message": data["error"] ?? "Login failed",
      };
    }
  } catch (e, stackTrace) {
    print("🔥 LOGIN EXCEPTION");
    print("ERROR: $e");
    print("STACKTRACE: $stackTrace");

    return {
      "success": false,
      "message": "Server error",
      "error": e.toString(),
    };
  }
}


/// -------------------------
/// CREATE MANAGER ACCOUNT
/// -------------------------
Future<Map<String, dynamic>> createAccount({
  required String username,
  required String password,
  required String firstName,
  required String lastName,
  required String phoneNumber,
}) async {
  final url =
      Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/create-account/");

  final payload = {
    "username": username.trim(),
    "password": password.trim(),
    "first_name": firstName.trim(),
    "last_name": lastName.trim(),
    "phoneNumber": phoneNumber.trim(),
  };

  try {
    final res = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: jsonEncode(payload),
    );

    final data = jsonDecode(res.body);

    if (res.statusCode == 201 || res.statusCode == 200) {
      return {
        "success": true,
        "managerId": data["manager_id"],
      };
    } else {
      return {
        "success": false,
        "message": data["error"] ?? "Account creation failed",
      };
    }
  } catch (e) {
    return {
      "success": false,
      "message": "Server error",
      "error": e.toString(),
    };
  }
}
