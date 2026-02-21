import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'variables.dart'; // ReservationItem, ReservationFilter, etc.
import 'longPressDetailes.dart'; // LongPressDetails widget

class ReservationList extends StatefulWidget {
  final DateTime? selectedDate;
  final ReservationFilter filter;

  const ReservationList({
    super.key,
    this.selectedDate,
    required this.filter,
  });

  @override
  State<ReservationList> createState() => _ReservationListState();
}

class _ReservationListState extends State<ReservationList> {
  // Use FutureBuilder for cleaner state management
  Future<List<ReservationItem>>? _reservationsFuture;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchReservations();
  }

  // Re-fetch when filters change
  @override
  void didUpdateWidget(covariant ReservationList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate != widget.selectedDate ||
        oldWidget.filter != widget.filter) {
      _fetchReservations();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchReservations() async {
    setState(() {
      _reservationsFuture = _internalFetch();
    });
  }

  Future<List<ReservationItem>> _internalFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");
    if (token == null) throw Exception("Authentication token not found.");

    final res = await http.get(
      Uri.parse(_buildUrl()),
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );

    if (res.statusCode != 200) {
      throw Exception('Failed to load reservations (Status code: ${res.statusCode})');
    }

    final decoded = jsonDecode(res.body);
    List list;

    if (decoded is List) {
      list = decoded;
    } else if (decoded is Map && decoded.containsKey("results")) {
      list = decoded["results"];
    } else {
      throw Exception("Unexpected API response structure.");
    }

    final parsed = list.map((e) => ReservationItem.fromJson(e)).toList();
    parsed.sort((a, b) => _timeToMinutes(a.startTime).compareTo(_timeToMinutes(b.startTime)));

    return parsed;
  }

  // Helper methods (unchanged)
  int _timeToMinutes(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return 0;
    try {
      final parts = timeStr.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      return hour * 60 + minute;
    } catch (e) {
      return 0;
    }
  }

  String _buildUrl() {
    // This function logic remains the same
    final base = "${dotenv.env['BACKEND_URL']}/api/manager/transactions/";
    final params = <String, String>{};
    String fmt(DateTime d) => "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

    if (widget.selectedDate != null) {
      final baseDate = widget.selectedDate!;
      if (widget.filter == ReservationFilter.today) {
        params["date"] = fmt(baseDate);
      } else if (widget.filter == ReservationFilter.week) {
        final start = baseDate.subtract(Duration(days: baseDate.weekday - 1));
        final end = start.add(const Duration(days: 6));
        params["start_date"] = fmt(start);
        params["end_date"] = fmt(end);
      } else if (widget.filter == ReservationFilter.month) {
        final start = DateTime(baseDate.year, baseDate.month, 1);
        final end = DateTime(baseDate.year, baseDate.month + 1, 0);
        params["start_date"] = fmt(start);
        params["end_date"] = fmt(end);
      }
    }
    return Uri.parse(base).replace(queryParameters: params).toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF8FAFC), // A lighter, cleaner background
      child: RefreshIndicator(
        onRefresh: _fetchReservations,
        child: FutureBuilder<List<ReservationItem>>(
          future: _reservationsFuture,
          builder: (context, snapshot) {
            // Loading State with Skeleton UI
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildSkeletonLoader();
            }

            // Error State
            if (snapshot.hasError) {
              return _errorState("Error loading data", "${snapshot.error}");
            }

            // Empty State
            final data = snapshot.data ?? [];
            if (data.isEmpty) {
              return _emptyState();
            }

            // Data Loaded State
            return ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 80), // Add bottom padding
              itemCount: data.length,
              itemBuilder: (context, index) {
                return ReservationCard(reservation: data[index]);
              },
            );
          },
        ),
      ),
    );
  }

  // --- State Widgets ---

  Widget _buildSkeletonLoader() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 80),
      itemCount: 5, // Show 5 skeleton cards
      itemBuilder: (context, index) => const SkeletonCard(),
    );
  }

  Widget _emptyState() {
    return Center(
      child: SingleChildScrollView( // Makes it scrollable on small screens
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_note_outlined, size: 60, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text(
              "No Reservations",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 4),
            Text(
              "There are no reservations for the selected period.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorState(String title, String subtitle) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_rounded, size: 60, color: Colors.red.shade200),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }
}

// --- NEW INFORMATION-RICH CARD WIDGET ---
class ReservationCard extends StatelessWidget {
  final ReservationItem reservation;

  const ReservationCard({super.key, required this.reservation});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        clipBehavior: Clip.antiAlias, // Ensures InkWell respects the border radius
        child: InkWell(
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent, // Important for rounded corners
              barrierColor: Colors.black.withOpacity(0.4), // Dimming effect
              builder: (_) => LongPressDetails(reservationId: reservation.reservationId),
            );
          },
          child: IntrinsicHeight(
            child: Row(
              children: [
                // Colored side-border
                Container(
                  width: 6,
                  color: const Color(0xFF10B981), // Emerald Green
                ),
                // Main content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTimeRow(),
                        const SizedBox(height: 16),
                        _buildDetailRow(
                          Icons.person_outline,
                          "${reservation.firstName ?? ''} ${reservation.lastName ?? ''}".trim(),
                        ),
                        const SizedBox(height: 8),
                        _buildDetailRow(
                          Icons.sports_tennis_outlined,
                          reservation.courtName ?? 'N/A',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimeRow() {
    return Row(
      children: [
        _buildTimeSlot(reservation.startTime ?? '--:--'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.grey.shade400),
        ),
        _buildTimeSlot(reservation.endTime ?? '--:--'),
      ],
    );
  }

  Widget _buildTimeSlot(String time) {
    return Text(
      time,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: Color(0xFF1E293B), // Dark Slate Gray
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade500),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF475569), // Lighter Slate Gray
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// --- NEW SKELETON CARD FOR LOADING STATE ---
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _skeletonBox(width: 150, height: 20), // Time row
          const SizedBox(height: 16),
          _skeletonBox(width: 200, height: 16), // Client name
          const SizedBox(height: 8),
          _skeletonBox(width: 120, height: 16), // Court name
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
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
