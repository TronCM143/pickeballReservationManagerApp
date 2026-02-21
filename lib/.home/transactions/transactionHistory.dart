import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _days = [];
  double _totalApproved = 0.0;

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchTransactionHistory();
  }

  Future<void> _fetchTransactionHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('admin_access');
      if (token == null) throw Exception('No authentication token found');

      final uri = Uri.parse('${dotenv.env['BACKEND_URL']}/api/manager/transaction/transaction_history/');

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to load transactions: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);

      if (data['success'] != true) {
        throw Exception(data['error'] ?? 'Unknown server error');
      }

      setState(() {
        _totalApproved = (data['totalApproved'] as num?)?.toDouble() ?? 0.0;
        _days = List<Map<String, dynamic>>.from(data['days'] ?? []);
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredDays {
    if (_searchQuery.isEmpty) return _days;

    final query = _searchQuery.toLowerCase().trim();

    return _days.map((day) {
      final filteredTxs = (day['transactions'] as List<dynamic>).where((tx) {
        final t = tx as Map<String, dynamic>;
        final gcash = (t['gcashNumber'] ?? '').toString().toLowerCase();
        final remarks = (t['remarks'] ?? '').toString().toLowerCase();
        final status = (t['status'] ?? '').toString().toLowerCase();
        return gcash.contains(query) || remarks.contains(query) || status.contains(query);
      }).toList();

      if (filteredTxs.isEmpty) return null;

      return {
        ...day,
        'transactions': filteredTxs,
      };
    }).whereType<Map<String, dynamic>>().toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredDays = _filteredDays;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Revenue History',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.2),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue.shade900,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 2,
      ),
      body: Column(
        children: [
          // Search + Total summary
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                TextField(
                  onChanged: (value) => setState(() => _searchQuery = value.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    prefixIcon: Icon(Icons.search_rounded, color: Colors.blue.shade600),
                    filled: true,
                    fillColor: Colors.blue.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Approved',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.blueGrey.shade700,
                        ),
                      ),
                      Text(
                        '₱${NumberFormat("#,##0.00").format(_totalApproved)}',
                        style: TextStyle(
                          fontSize: 35,
                          fontWeight: FontWeight.w900,
                          color: Colors.blue.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.blue))
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.error_outline_rounded, size: 64, color: Colors.red.shade400),
                              const SizedBox(height: 16),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.red.shade700, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filteredDays.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 72,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchQuery.isEmpty ? 'No transactions yet' : 'No matching transactions',
                                  style: TextStyle(fontSize: 17, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            color: Colors.blue.shade700,
                            onRefresh: _fetchTransactionHistory,
                            child: ListView.builder(
                              padding: const EdgeInsets.only(top: 8, bottom: 32),
                              itemCount: filteredDays.length,
                              itemBuilder: (context, index) {
                                final day = filteredDays[index];
                                final dateStr = day['date'] as String;
                                final txs = day['transactions'] as List<dynamic>;

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Date header
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(20, 20, 16, 8),
                                      child: Text(
                                        DateFormat('MMMM d, yyyy').format(DateTime.parse(dateStr)),
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.blueGrey.shade800,
                                        ),
                                      ),
                                    ),

                                    // Transactions
                                    ...txs.map((txMap) {
                                      final tx = txMap as Map<String, dynamic>;
                                      final status = tx['status'] as String;
                                      final amount = (tx['amount'] as num).toDouble();

                                      Color statusColor;
                                      String prefix = '';
                                      IconData? statusIcon;

                                      switch (status.toLowerCase()) {
                                        case 'approved':
                                          statusColor = Colors.green.shade700;
                                          prefix = '+';
                                          statusIcon = Icons.check_circle_outline_rounded;
                                          break;
                                        case 'rejected':
                                          statusColor = Colors.red.shade700;
                                          prefix = '-';
                                          statusIcon = Icons.cancel_outlined;
                                          break;
                                        default: // Pending / others
                                          statusColor = Colors.orange.shade800;
                                          prefix = '';
                                          statusIcon = Icons.hourglass_empty_rounded;
                                      }

                                      return Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                        child: Card(
                                          elevation: 1,
                                          shadowColor: Colors.blue.shade100,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                          child: Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Text(
                                                      '$prefix${NumberFormat("#,##0.00").format(amount)}',
                                                      style: TextStyle(
                                                        fontSize: 19,
                                                        fontWeight: FontWeight.w700,
                                                        color: statusColor,
                                                      ),
                                                    ),
                                                    const Spacer(),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                      decoration: BoxDecoration(
                                                        color: statusColor.withOpacity(0.1),
                                                        borderRadius: BorderRadius.circular(20),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          if (statusIcon != null) ...[
                                                            Icon(statusIcon, size: 16, color: statusColor),
                                                            const SizedBox(width: 6),
                                                          ],
                                                          Text(
                                                            status,
                                                            style: TextStyle(
                                                              fontSize: 13,
                                                              fontWeight: FontWeight.w600,
                                                              color: statusColor,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 12),
                                                Text(
                                                  'GCash: ${tx['gcashNumber'] ?? '—'}',
                                                  style: TextStyle(
                                                    fontSize: 15,
                                                    color: Colors.blueGrey.shade800,
                                                  ),
                                                ),
                                                if (tx['remarks']?.toString().isNotEmpty ?? false) ...[
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    tx['remarks'],
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      color: Colors.grey.shade700,
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(height: 8),
                                                Text(
                                                  tx['timeReceived'] ?? '',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: Colors.grey.shade500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ],
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}