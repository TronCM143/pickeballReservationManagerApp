import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/intl.dart';

// No changes needed for ReservationCache, it's well-structured.
class ReservationCache {
  static final Map<String, Map<String, dynamic>> _cache = {};

  static Future<Map<String, dynamic>> getReservation(
      String reservationId,
      ) async {
    if (_cache.containsKey(reservationId)) {
      return _cache[reservationId]!;
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");
    final res = await http.get(
      Uri.parse(
        "${dotenv.env['BACKEND_URL']}/api/manager/reservations/$reservationId/",
      ),
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );
    if (res.statusCode != 200) {
      throw Exception("Failed to load reservation details.");
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    _cache[reservationId] = decoded;
    return decoded;
  }
}

class LongPressDetails extends StatefulWidget {
  final String reservationId;

  const LongPressDetails({
    super.key,
    required this.reservationId,
  });

  @override
  State<LongPressDetails> createState() => _LongPressDetailsState();
}

class _LongPressDetailsState extends State<LongPressDetails> {
  Future<Map<String, dynamic>>? _reservationFuture;

  @override
  void initState() {
    super.initState();
    _reservationFuture = ReservationCache.getReservation(widget.reservationId);
  }

  // --- Main Build Method ---
  @override
  Widget build(BuildContext context) {
    return Container(
      // Added background color and rounded corners to the sheet itself
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC), // A very light, clean background
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDragHandle(),
            // Use FutureBuilder to handle loading/error/data states cleanly
            FutureBuilder<Map<String, dynamic>>(
              future: _reservationFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildSkeletonLoader();
                }
                if (snapshot.hasError) {
                  return _buildErrorState("Error: ${snapshot.error}");
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildErrorState("No details found for this reservation.");
                }
                // If we have data, build the content
                return _buildContent(snapshot.data!);
              },
            ),
          ],
        ),
      ),
    );
  }

  // --- UI Builder Methods ---

  Widget _buildContent(Map<String, dynamic> data) {
    // Safely extract data with default values
    final clientName = "${data['lastName'] ?? ''}, ${data['firstName'] ?? 'N/A'}";
    final createdAt = _formatDate(data['createdAt']);
    final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
    final transactionId = data['transactionId']?.toString() ?? "—";
    final gcashNumber = data['gcashNumber']?.toString() ?? "—";
    final isApproved = data['isApproved'] == true;
    final isPaid = data['isPaid'] == true;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Reservation Details",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
              _buildStatusPill(isApproved: isApproved, isPaid: isPaid),
            ],
          ),
          const SizedBox(height: 24),

          // Details Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                _buildDetailRow(
                  icon: Icons.person_outline,
                  label: "Client",
                  value: clientName,
                  iconColor: Colors.blue.shade700,
                ),
                _divider(),
                _buildDetailRow(
                  icon: Icons.calendar_today_outlined,
                  label: "Created On",
                  value: createdAt,
                  iconColor: Colors.purple.shade600,
                ),
                _divider(),
                _buildDetailRow(
                  icon: Icons.payments_outlined,
                  label: "Amount",
                  value: NumberFormat.currency(locale: 'en_PH', symbol: '₱ ').format(amount),
                  iconColor: Colors.green.shade700,
                ),
                _divider(),
                _buildDetailRow(
                  icon: Icons.receipt_long_outlined,
                  label: "Transaction ID",
                  value: transactionId,
                  iconColor: Colors.orange.shade800,
                ),
                _divider(),
                _buildDetailRow(
                  icon: Icons.phone_android_outlined,
                  label: "GCash Number",
                  value: gcashNumber,
                  iconColor: Colors.lightBlue.shade600,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill({required bool isApproved, required bool isPaid}) {
    String text;
    Color color;
    IconData icon;

    if (isApproved) {
      text = "Approved";
      color = Colors.green.shade700;
      icon = Icons.check_circle_outline;
    } else if (isPaid) {
      text = "Pending";
      color = Colors.amber.shade800;
      icon = Icons.hourglass_top_rounded;
    }
    else {
      text = "Unpaid";
      color = Colors.red.shade600;
      icon = Icons.error_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // --- Helper and State Widgets ---

  Widget _buildDragHandle() {
    return Container(
      width: 44,
      height: 5,
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _divider() => Divider(height: 1, color: Colors.grey.shade200);

  Widget _buildSkeletonLoader() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _skeletonBox(width: 200, height: 24),
          const SizedBox(height: 24),
          _skeletonBox(width: double.infinity, height: 280),
        ],
      ),
    );
  }

  Widget _skeletonBox({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              "Something went wrong",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  // --- Utility Functions ---

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return "—";
    try {
      return DateFormat("MMM d, y 'at' hh:mm a").format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso; // Fallback to original string if parsing fails
    }
  }
}
