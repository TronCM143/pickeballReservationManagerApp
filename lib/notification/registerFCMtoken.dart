import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> registerFcmToken() async {
  final prefs = await SharedPreferences.getInstance();
  final access = prefs.getString("admin_access");

  if (access == null) return;

  final token = await FirebaseMessaging.instance.getToken();
  if (token == null) return;

  final url = Uri.parse(
    "${dotenv.env['BACKEND_URL']}/api/notifications/register-token/"
  );

  await http.post(
    url,
    headers: {
      "Authorization": "Bearer $access",
      "Content-Type": "application/json",
    },
    body: jsonEncode({
      "fcmToken": token,
      "platform": "mobile",
    }),
  );
}
