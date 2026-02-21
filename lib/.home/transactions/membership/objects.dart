import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class MembershipDraft {
  String? areaId;
  String? areaName;
  String? courtName;
  String? courtId;
  String? durationType; // weekly | monthly
  String? name;
  double? price;
  List<Map<String, dynamic>> inclusions = [];

  /// Submit to backend
  Future<Map<String, dynamic>> submit() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");

    if (token == null) {
      return {"success": false, "message": "Admin not authenticated"};
    }

    final baseUrl = dotenv.env["BACKEND_URL"];

    if (baseUrl == null) {
      return {"success": false, "message": "BACKEND_URL not set in .env"};
    }

    final url = Uri.parse(
      "$baseUrl/api/manager/adding_membership/"
    );

    try {
      final response = await http.post(
        url,
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json"
        },
        body: jsonEncode({
          "areaId": areaId,
          "courtId": courtId,
          "durationType": durationType,
          "name": name,
          "price": price,
          "inclusions": inclusions
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          "success": true,
          "data": data
        };
      } else {
        return {
          "success": false,
          "message": data["error"] ?? "Failed to create membership"
        };
      }

    } catch (e) {
      return {
        "success": false,
        "message": e.toString()
      };
    }
  }
}