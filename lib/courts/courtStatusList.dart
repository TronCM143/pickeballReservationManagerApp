import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AreaCourtsStatusPage extends StatefulWidget {
  final String areaId;
  final String areaName;

  const AreaCourtsStatusPage({
    super.key,
    required this.areaId,
    required this.areaName,
  });

  @override
  State<AreaCourtsStatusPage> createState() => _AreaCourtsStatusPageState();
}

class _AreaCourtsStatusPageState extends State<AreaCourtsStatusPage> {
  late Future<List<Map<String, dynamic>>> _courtsFuture;

  @override
  void initState() {
    super.initState();
    _courtsFuture = _fetchAreaCourts();
  }

  Future<List<Map<String, dynamic>>> _fetchAreaCourts() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");

    if (token == null) {
      throw Exception("No authentication token found");
    }

    final url = Uri.parse(
        "${dotenv.env['BACKEND_URL']}/api/manager/courts/?areaId=${widget.areaId}",
    );

    final response = await http.get(
      url,
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data['courts'] ?? []);
    } else {
      throw Exception(
        "Failed to load courts: ${response.statusCode} - ${response.body}",
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.areaName),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _courtsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  "Error loading courts:\n${snapshot.error}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          final courts = snapshot.data ?? [];

          if (courts.isEmpty) {
            return const Center(
              child: Text(
                "No courts found in this area",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: courts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final court = courts[index];
              final name = court['name'] ?? 'Unnamed Court';
              final status = (court['status'] ?? 'available').toString().toLowerCase();

              final isAvailable = status == 'available';

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isAvailable ? Colors.green.shade200 : Colors.red.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.sports_tennis,
                      color: isAvailable ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      isAvailable ? "Available" : "Unavailable",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isAvailable ? Colors.green.shade700 : Colors.red.shade700,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}