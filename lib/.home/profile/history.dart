import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class ActivityTimelinePage extends StatefulWidget {
  const ActivityTimelinePage({super.key});

  @override
  State<ActivityTimelinePage> createState() => _ActivityTimelinePageState();
}

class _ActivityTimelinePageState extends State<ActivityTimelinePage> {
  List timeline = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchTimeline();
  }

  Future<void> fetchTimeline() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");

    final url = Uri.parse(
      "${dotenv.env["BACKEND_URL"]}/api/manager/activity-timeline/",
    );

    final res = await http.get(url, headers: {
      "Authorization": "Bearer $token",
      "Content-Type": "application/json",
    });

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      setState(() {
        timeline = data["timeline"];
        loading = false;
      });
    }
  }

  IconData getIcon(String type) {
    switch (type) {
      case "reservation_received":
        return Icons.event_note;
      case "reservation_approved":
        return Icons.check_circle;
      case "payment_received":
        return Icons.payments;
      case "reservation_ended":
        return Icons.timer_off;
      case "area_created":
        return Icons.map;
      case "court_created":
        return Icons.sports_tennis;
      default:
        return Icons.history;
    }
  }

  Color getColor(String type) {
    switch (type) {
      case "reservation_received":
        return Colors.blue;
      case "reservation_approved":
        return Colors.green;
      case "payment_received":
        return Colors.purple;
      case "reservation_ended":
        return Colors.grey;
      case "area_created":
        return Colors.orange;
      case "court_created":
        return Colors.teal;
      default:
        return Colors.black;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Activity Timeline")),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: timeline.length,
              itemBuilder: (context, index) {
                final item = timeline[index];
                final date = DateTime.parse(item["timestamp"]);
                final formatted =
                    DateFormat("MMM dd, yyyy • hh:mm a").format(date);

                return ListTile(
                  leading: Icon(
                    getIcon(item["type"]),
                    color: getColor(item["type"]),
                  ),
                  title: Text(
                    item["title"],
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "${item["description"]}\n$formatted",
                  ),
                  isThreeLine: true,
                );
              },
            ),
    );
  }
}