// Consolidated fetch function to get Areas AND their Courts in one go
import 'dart:convert';

import 'package:day16_shopping/courts/courtVariables.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

Future<List<Area>> getFullAreaData() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString("admin_access");
  final managerUid = prefs.getString("manager_uid");

  if (token == null || managerUid == null) throw Exception("Unauthorized");

  // 1. Fetch Areas
  final res = await http.get(
    Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/areas/"),
    headers: {"Authorization": "Bearer $token"},
  );

  if (res.statusCode != 200) throw Exception("Failed to load areas");

  final List data = jsonDecode(res.body);
  List<Area> areas = data.map((e) => Area.fromJson(e)).toList();

  // 2. Fetch Courts for all areas in parallel (Much faster)
  await Future.wait(areas.map((area) async {
    final courtRes = await http.get(
      Uri.parse(
          "${dotenv.env['BACKEND_URL']}/api/manager/courts/?areaId=${area.id}"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (courtRes.statusCode == 200) {
      final List courtData = jsonDecode(courtRes.body);
      area.courts
        ..clear()
        ..addAll(courtData.map((e) => Court.fromJson(e)));
    }
  }));

  return areas;
}

Future<void> addCourtApi({
  required String areaId,
  required String name,
  required double rate,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString("admin_access");
  final managerUid = prefs.getString("manager_uid");
  if (token == null) throw Exception("Unauthorized");

  final res = await http.post(
    Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/courts/create/"),
    headers: {
      "Authorization": "Bearer $token",
      "Content-Type": "application/json",
    },
    body: jsonEncode({
      "name": name,
      "areaId": areaId,
      "rate": rate,
      "managerUid": managerUid,
    }),
  );
  if (res.statusCode != 201) throw Exception("Failed to add court");
}
