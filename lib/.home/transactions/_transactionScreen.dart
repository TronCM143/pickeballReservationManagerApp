import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'variables.dart';
import 'transactionCard.dart';
import 'transactionSummary.dart';
import 'transactionHistory.dart';
class TransactionManageListPage extends StatefulWidget {
  const TransactionManageListPage({super.key});

  @override
  State<TransactionManageListPage> createState() =>
      _TransactionManageListPageState();
}

class _TransactionManageListPageState extends State<TransactionManageListPage>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool loading = true;
  List<Reservation> reservations = [];

  String selectedStatus = "all"; // "all", "pending", "approved", "rejected"

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fetchReservations();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  Future<void> _fetchReservations() async {
    setState(() => loading = true);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");
    if (token == null) return;

    final res = await http.get(
      Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/reservations/all/"),
      headers: {"Authorization": "Bearer $token"},
    );

    if (res.statusCode == 200) {
      final List list = jsonDecode(res.body);
      reservations = list.map((e) => Reservation.fromJson(e)).toList();
    }
    print("Sample isApproved: ${reservations.firstOrNull?.isApproved} (${reservations.firstOrNull?.isApproved.runtimeType})");
    setState(() => loading = false);
  }
List<Reservation> get filteredReservations {
  List<Reservation> result = reservations;

  // 1. Status filter
  if (selectedStatus != "all") {
    if (selectedStatus == "approved") {
      result = result.where((r) => r.isApproved == true).toList();
    } else if (selectedStatus == "rejected") {
      result = result.where((r) => r.isApproved == false).toList();
    } else if (selectedStatus == "pending") {
      result = result.where((r) => r.isApproved == null).toList();
    }
  }

  // 2. Search filter
  if (_searchQuery.isNotEmpty) {
    final query = _searchQuery.toLowerCase();

    result = result.where((r) {
      final fullName = "${r.firstName} ${r.lastName}".toLowerCase();
      final gcash = r.gcashNumber.toLowerCase();
      final id = r.id.toLowerCase();

      return fullName.contains(query) ||
             gcash.contains(query) ||
             id.contains(query);
    }).toList();
  }

  return result;
}


  Future<void> _updateStatus(String id, bool action) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");
    if (token == null) return;

    final res = await http.post(
      Uri.parse(
        "${dotenv.env['BACKEND_URL']}/api/manager/reservationApproval/$id/",
      ),
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"action": action}),
    );

    if (res.statusCode == 200) {
      _fetchReservations();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to update reservation")),
      );
    }
  }Widget _buildStatusTabs() {
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.grey.shade50,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.grey.shade200),
    ),
    child: Row(
      children: [
        Expanded(
          child: _cleanStatusTab("All", "all"),
        ),
        Expanded(
          child: _cleanStatusTab(
            "Approved",
            "approved",
            activeColor: const Color(0xFF166534),
          ),
        ),
        Expanded(
          child: _cleanStatusTab(
            "Pending",
            "pending",
            activeColor: const Color(0xFFD97706),
          ),
        ),
        Expanded(
          child: _cleanStatusTab(
            "Rejected",
            "rejected",
            activeColor: const Color(0xFFDC2626),
          ),
        ),
      ],
    ),
  );
}


  Widget _cleanStatusTab(
      String label,
      String value, {
        Color activeColor = Colors.grey,
      }) {
    final isActive = selectedStatus == value;
    final textColor = isActive ? activeColor : Colors.grey.shade700;
    final bgColor = isActive ? activeColor.withOpacity(0.08) : Colors.transparent;

    return GestureDetector(
      onTap: () {
        setState(() => selectedStatus = value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Center(child:Row(
          mainAxisSize: MainAxisSize.min,
          children: [

            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              style: TextStyle(
                color: textColor,
                fontSize: 15.5,
                fontWeight: isActive ? FontWeight.w900 : FontWeight.w200,
                letterSpacing: -0.1,
              ),
              child: Text(label),
            ),
          ],
        ),),
      ),
    );
  }

  Widget _tab(String label, String value, Color activeBg, Color activeText) {
    final isActive = selectedStatus == value;

    return GestureDetector(
      onTap: () => setState(() => selectedStatus = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? activeBg : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isActive ? activeText.withOpacity(0.2) : Colors.grey.shade200,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? activeText : Colors.grey.shade500,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            fontSize: 20,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _fetchReservations,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // ── Analytics header ── always visible
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TransactionHistoryScreen(),
                  ),
                );
              },
              child: const TransactionSummary(),
            ),


           // ── NEW: Search bar ──
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(999), // pill shape like your tabs
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          color: Colors.grey,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: const InputDecoration(
                              hintText: 'Search by name, email or ID...',
                              border: InputBorder.none,
                              hintStyle: TextStyle(
                                color: Colors.grey,
                                fontSize: 15,
                              ),
                              contentPadding: EdgeInsets.symmetric(vertical: 12),
                            ),
                            style: const TextStyle(
                              fontSize: 15,
                              color: Colors.black87,
                            ),
                            cursorColor: Colors.blueAccent,
                            textInputAction: TextInputAction.search,
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.grey,
                              size: 20,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              _searchController.clear();
                              // setState already handled by listener
                            },
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

            // ── Filter tabs ──
            _buildStatusTabs(),

            const SizedBox(height: 5),

            // ── Content area ──
            if (reservations.isEmpty)
              _buildEmptyState("No transactions found in the system")
            else if (filteredReservations.isEmpty)
              _buildEmptyState(
                selectedStatus == "all"
                    ? "No transactions match the current view"
                    : "No ${selectedStatus} transactions found",
              )
            else
              ...filteredReservations.map(
                    (tx) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TransactionCard(
                    tx: tx,
                    formattedDate: formatTxDate(tx.createdAt),
                    onApprove: () => _updateStatus(tx.id, true),
                    onReject: () => _updateStatus(tx.id, false),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
  Widget _buildEmptyState(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          if (selectedStatus != "all") ...[
            const SizedBox(height: 8),
            Text(
              "Try switching to another filter",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ],
      ),
    );
  }


  String formatTxDate(DateTime date) {
    return DateFormat('MMM dd, yyyy • hh:mm a').format(date);
  }
}