// lib/widgets/dashboard_summary.dart  (or wherever you prefer)

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Reusable widget that shows total Areas & Courts count
/// Automatically loads manager_uid and admin_access from SharedPreferences
class DashboardSummary extends StatelessWidget {
  const DashboardSummary({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _fetchDashboardSummary(),
      builder: (context, snapshot) {
        // While loading → small placeholder (keeps layout stable)
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 100,
            child: Center(
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          );
        }

        // On error, missing data, no token → silent (non-critical UI)
        if (snapshot.hasError ||
            !snapshot.hasData ||
            snapshot.data!.isEmpty ||
            snapshot.data!['areas'] == null) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!;
        final areasCount = (data['areas'] as num?)?.toInt() ?? 0;
        final courtsCount = (data['courts'] as num?)?.toInt() ?? 0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              _StatCard(
                title: "Areas",
                value: areasCount.toString(),
                icon: Icons.map_outlined,
                color: Colors.blue,
              ),
              const SizedBox(width: 12),
              _StatCard(
                title: "Courts",
                value: courtsCount.toString(),
                icon: Icons.sports_tennis_outlined,
                color: Colors.green,
              ),
            ],
          ),
        );
      },
    );
  }

  Future<Map<String, dynamic>> _fetchDashboardSummary() async {
    final prefs = await SharedPreferences.getInstance();

    final managerId = prefs.getString("manager_uid");
    final token = prefs.getString("admin_access");

    if (managerId == null || token == null) {
      // Return empty map → UI will show nothing
      return {};
    }

    final uri = Uri.parse(
      "${dotenv.env['BACKEND_URL']}/api/manager/dashboard-summary/?managerId=$managerId",
    );

    try {
      final response = await http.get(
        uri,
        headers: {
          "Authorization": "Bearer $token",
          "Accept": "application/json",
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }

      // Non-200 → treat as empty (silent fail)
      return {};
    } catch (e) {
      // Network error, timeout, etc. → silent
      return {};
    }
  }
}

/// Internal card widget
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.14), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}