import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:convert';
import 'membership/adding.dart';
import 'membership/objects.dart';

class TransactionSummary extends StatefulWidget {
  const TransactionSummary({super.key});

  @override
  State<TransactionSummary> createState() => _TransactionSummaryState();
}

class _TransactionSummaryState extends State<TransactionSummary> {
  bool loadingMonthly = true;
  bool loadingChart = true;

  double currentMonthlyRevenue = 0;
  List<double> monthlyRevenues = [];
  List<String> monthLabels = [];

  // Colors for consistent branding
  final Color primaryBlue = const Color(0xFF2563EB);
  final Color backgroundBlue = const Color(0xFFF8FAFC);
  final Color darkBlue = const Color(0xFF1E3A8A);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _monthlySales();
      _fetchMonthlyRevenue();
    });
  }

  Future<void> _fetchMonthlyRevenue() async {
    final prefs = await SharedPreferences.getInstance();
    final managerUid = prefs.getString("manager_uid");
    if (managerUid == null) {
      setState(() => loadingChart = false); // Stop loading if no UID
      return;
    };

    final url = "${dotenv.env['BACKEND_URL']}/api/manager/transaction/last_six_month_revenue/?manager_uid=$managerUid";

    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode != 200) {
        setState(() => loadingChart = false);
        return;
      }

      final body = jsonDecode(res.body);
      final months = body["months"] as List<dynamic>;

      setState(() {
        monthlyRevenues = months.map((m) => (m["total"] as num).toDouble()).toList();
        monthLabels = months.map((m) => m["label"] as String).toList();
        loadingChart = false;
      });
    } catch (e) {
      debugPrint("6-month revenue error: $e");
      setState(() => loadingChart = false);
    }
  }

  Future<void> _monthlySales() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final managerUid = prefs.getString("manager_uid");
      final token = prefs.getString("admin_access");

      if (managerUid == null || token == null) {
        setState(() => loadingMonthly = false);
        return;
      }

      final url = "${dotenv.env['BACKEND_URL']}/api/manager/transaction/monthly_sales/?manager_uid=$managerUid";
      final res = await http.get(Uri.parse(url), headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      });

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        setState(() {
          currentMonthlyRevenue = (body["totalSales"] as num?)?.toDouble() ?? 0;
          loadingMonthly = false;
        });
      } else {
        setState(() => loadingMonthly = false);
      }
    } catch (e) {
      setState(() => loadingMonthly = false);
    }
  }

  String _formatMoney(double value) {
    return NumberFormat.compactCurrency(
      locale: 'en_PH',
      symbol: '₱',
      decimalDigits: 0,
    ).format(value);
  }

  @override
  Widget build(BuildContext context) {
    if (loadingMonthly || loadingChart) return _buildSkeleton();

    final double maxDataValue = monthlyRevenues.isEmpty ? 0 : monthlyRevenues.reduce(math.max);
    final double maxY = (maxDataValue * 1.3).clamp(1000.0, double.infinity);
    final double leftInterval = (maxY / 4).roundToDouble();

    return Container(
      color: backgroundBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          // Only build chart if there is data
          if (monthlyRevenues.isNotEmpty && monthLabels.isNotEmpty)
            _buildChartCard(maxY, leftInterval)
          else
            _buildEmptyChartState(), // Show an empty state
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // MODIFIED: Added a button on the right
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 16, 24), // Adjusted padding
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left side title
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.analytics_outlined, size: 18, color: primaryBlue),
                      const SizedBox(width: 8),
                      Text(
                        "MONTHLY REVENUE",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: primaryBlue.withOpacity(0.8),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2).format(currentMonthlyRevenue),
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: darkBlue,
                      letterSpacing: -1,
                    ),
                  ),
                ],
              ),
              // NEW: View Subscribers Button
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) =>  SelectAreaPage(draft: MembershipDraft())),
                  );
                },
                icon: Icon(Icons.people_alt_outlined, size: 18, color: primaryBlue),
                label: Text(
                  "View Subscribers",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: primaryBlue.withOpacity(0.1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(double maxY, double leftInterval) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 220,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(12, 24, 24, 12),
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (val) => FlLine(
                color: Colors.grey.withOpacity(0.1),
                strokeWidth: 1,
              ),
            ),
            titlesData: FlTitlesData(
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: 1,
                  getTitlesWidget: (val, meta) {
                    int idx = val.toInt();
                    if (idx < 0 || idx >= monthLabels.length) return const SizedBox();
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        monthLabels[idx],
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 45,
                  getTitlesWidget: (value, meta) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        _formatMoney(value),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  },
                  interval: leftInterval > 0 ? leftInterval : 250,
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            minX: 0,
            maxX: (monthLabels.length - 1).toDouble(),
            minY: 0,
            maxY: maxY,
            lineBarsData: [
              LineChartBarData(
                spots: monthlyRevenues.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
                isCurved: true,
                color: primaryBlue,
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [primaryBlue.withOpacity(0.1), Colors.transparent],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // NEW: Widget to show when there's no chart data
  Widget _buildEmptyChartState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 220,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bar_chart_outlined, size: 40, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              const Text(
                "No revenue data for the past 6 months",
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB)));
  }
}
