import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// -------------------
// 1. DATA MODELS
// -------------------

enum ClientStatus { active, inactive }
enum SubscriptionTier { gold, silver, bronze, none }

class Client {
  final String name;
  final String profileImageUrl;
  final ClientStatus status;
  final SubscriptionTier subscription;
  final DateTime lastTransactionDate;
  final double lastTransactionAmount;

  const Client({
    required this.name,
    required this.profileImageUrl,
    required this.status,
    required this.subscription,
    required this.lastTransactionDate,
    required this.lastTransactionAmount,
  });
}

class ClientsPage extends StatefulWidget {
  const ClientsPage({super.key});

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  // Full list of clients (dummy data)
  final List<Client> _allClients = [
    Client(name: 'Eleanor Pena', profileImageUrl: 'https://i.pravatar.cc/150?img=1', status: ClientStatus.active, subscription: SubscriptionTier.gold, lastTransactionDate: DateTime.now().subtract(const Duration(days: 2)), lastTransactionAmount: 1500.00),
    Client(name: 'Cody Fisher', profileImageUrl: 'https://i.pravatar.cc/150?img=2', status: ClientStatus.active, subscription: SubscriptionTier.silver, lastTransactionDate: DateTime.now().subtract(const Duration(days: 5)), lastTransactionAmount: 750.50),
    Client(name: 'Jane Cooper', profileImageUrl: 'https://i.pravatar.cc/150?img=3', status: ClientStatus.inactive, subscription: SubscriptionTier.none, lastTransactionDate: DateTime.now().subtract(const Duration(days: 45)), lastTransactionAmount: 300.00),
    Client(name: 'Wade Warren', profileImageUrl: 'https://i.pravatar.cc/150?img=4', status: ClientStatus.active, subscription: SubscriptionTier.bronze, lastTransactionDate: DateTime.now().subtract(const Duration(days: 12)), lastTransactionAmount: 500.00),
    Client(name: 'Brooklyn Simmons', profileImageUrl: 'https://i.pravatar.cc/150?img=5', status: ClientStatus.active, subscription: SubscriptionTier.silver, lastTransactionDate: DateTime.now().subtract(const Duration(hours: 6)), lastTransactionAmount: 120.00),
    Client(name: 'Robert Fox', profileImageUrl: 'https://i.pravatar.cc/150?img=6', status: ClientStatus.inactive, subscription: SubscriptionTier.none, lastTransactionDate: DateTime.now().subtract(const Duration(days: 90)), lastTransactionAmount: 250.00),
    Client(name: 'Jacob Jones', profileImageUrl: 'https://i.pravatar.cc/150?img=7', status: ClientStatus.active, subscription: SubscriptionTier.gold, lastTransactionDate: DateTime.now().subtract(const Duration(days: 1)), lastTransactionAmount: 2200.75),
    Client(name: 'Cameron Williamson', profileImageUrl: 'https://i.pravatar.cc/150?img=8', status: ClientStatus.active, subscription: SubscriptionTier.bronze, lastTransactionDate: DateTime.now().subtract(const Duration(days: 25)), lastTransactionAmount: 450.00),
  ];

  // List to be displayed after filtering
  late List<Client> _filteredClients;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initially, show all clients
    _filteredClients = _allClients;
    // Listen for changes in the search bar
    _searchController.addListener(_filterClients);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterClients);
    _searchController.dispose();
    super.dispose();
  }

  void _filterClients() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredClients = _allClients.where((client) {
        return client.name.toLowerCase().contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('All Clients', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: Colors.black.withOpacity(0.1),
      ),
      body: Column(
        children: [
          // --- Search Bar ---
          _buildSearchBar(),
          // --- Client List ---
          Expanded(
            child: _filteredClients.isEmpty
                ? _buildEmptyState()
                : _buildClientList(),
          ),
        ],
      ),
    );
  }

  // -------------------
  // 3. WIDGET BUILDERS
  // -------------------

  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search by client name...',
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          filled: true,
          fillColor: const Color(0xFFF1F5F9),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  Widget _buildClientList() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredClients.length,
      itemBuilder: (context, index) {
        final client = _filteredClients[index];
        return ClientCard(client: client);
      },
      separatorBuilder: (context, index) => const SizedBox(height: 12),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 60, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text(
            'No clients found',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          Text(
            'Try adjusting your search.',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}

// -------------------
// 4. CLIENT CARD WIDGET
// -------------------

class ClientCard extends StatelessWidget {
  final Client client;

  const ClientCard({super.key, required this.client});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Top Row: Name, Avatar, and Status ---
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundImage: NetworkImage(client.profileImageUrl),
                backgroundColor: Colors.grey.shade200,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  client.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              StatusPill(status: client.status),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          // --- Bottom Row: Details ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildDetailItem(
                'Last Transaction',
                DateFormat('MMM d, yyyy').format(client.lastTransactionDate),
              ),
              _buildDetailItem(
                'Subscription',
                '${client.subscription.name.substring(0, 1).toUpperCase()}${client.subscription.name.substring(1)} Tier',
                alignment: CrossAxisAlignment.center,
              ),
              _buildDetailItem(
                'Last Sale',
                NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2).format(client.lastTransactionAmount),
                alignment: CrossAxisAlignment.end,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value, {CrossAxisAlignment alignment = CrossAxisAlignment.start}) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ],
    );
  }
}

// -------------------
// 5. HELPER WIDGETS
// -------------------

class StatusPill extends StatelessWidget {
  final ClientStatus status;

  const StatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final bool isActive = status == ClientStatus.active;
    final Color color = isActive ? Colors.green.shade700 : Colors.grey.shade600;
    final String text = isActive ? 'Active' : 'Inactive';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}
