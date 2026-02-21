  import 'package:flutter/material.dart';
  import 'package:intl/intl.dart'; // Add this to pubspec.yaml: intl: ^0.19.0 (or latest)
import 'package:firebase_core/firebase_core.dart';
  // Data model for a subscriber
class Membership {
  final String id;
  final String name;
  final String areaName;
  final String courtName;
  final String durationType;
  final int durationValue;
  final double price;
  final List<dynamic> inclusions;
  final bool isActive;

  Membership({
    required this.id,
    required this.name,
    required this.areaName,
    required this.courtName,
    required this.durationType,
    required this.durationValue,
    required this.price,
    required this.inclusions,
    required this.isActive,
  });
}


Future<void> fetchMemberships() async {
  final snapshot = await FirebaseFirestore.instance
      .collection("memberships")
      .where("managerUid", isEqualTo: 13)
      .where("isActive", isEqualTo: true)
      .get();

  List<Membership> loaded = [];

  for (var doc in snapshot.docs) {
    final data = doc.data();

    final areaDoc = await FirebaseFirestore.instance
        .collection("areas")
        .doc(data["areaId"])
        .get();

    final courtDoc = await FirebaseFirestore.instance
        .collection("areas")
        .doc(data["areaId"])
        .collection("courts")
        .doc(data["courtId"])
        .get();

    loaded.add(
      Membership(
        id: doc.id,
        name: data["name"],
        areaName: areaDoc.data()?["name"] ?? "-",
        courtName: courtDoc.data()?["name"] ?? "-",
        durationType: data["durationType"],
        durationValue: data["durationValue"],
        price: (data["price"] as num).toDouble(),
        inclusions: data["inclusions"] ?? [],
        isActive: data["isActive"],
      ),
    );
  }

  setState(() {
    memberships = loaded;
    isLoading = false;
  });
}

  class SubscribersPage extends StatelessWidget {
    SubscribersPage({super.key});

    static final DateFormat _dateFormat = DateFormat('MMM d, yyyy');

    // Dummy data with realistic renew dates (today: Feb 17, 2026)
    static final List<Subscriber> _weeklySubscribers = [
      Subscriber(
        name: 'Eleanor Pena',
        email: 'eleanor.pena@example.com',
        subscriptionType: 'Weekly',
        profileImageUrl: 'https://i.pravatar.cc/150?img=1',
        renewDate:  DateTime(2026, 2, 24), // ~1 week from today
      ),
      Subscriber(
        name: 'Cody Fisher',
        email: 'cody.fisher@example.com',
        subscriptionType: 'Weekly',
        profileImageUrl: 'https://i.pravatar.cc/150?img=2',
        renewDate:  DateTime(2026, 2, 20), // soon!
      ),
      Subscriber(
        name: 'Arlene McCoy',
        email: 'arlene.mccoy@example.com',
        subscriptionType: 'Weekly',
        profileImageUrl: 'https://i.pravatar.cc/150?img=5',
        renewDate:  DateTime(2026, 2, 28),
      ),
    ];

    static final List<Subscriber> _monthlySubscribers =  [
      Subscriber(
        name: 'Jane Cooper',
        email: 'jane.cooper@example.com',
        subscriptionType: 'Monthly',
        profileImageUrl: 'https://i.pravatar.cc/150?img=3',
        renewDate:  DateTime(2026, 3, 19),
      ),
      Subscriber(
        name: 'Wade Warren',
        email: 'wade.warren@example.com',
        subscriptionType: 'Monthly',
        profileImageUrl: 'https://i.pravatar.cc/150?img=4',
        renewDate:  DateTime(2026, 3, 15),
      ),
      Subscriber(
        name: 'Leslie Alexander',
        email: 'leslie.alexander@example.com',
        subscriptionType: 'Monthly',
        profileImageUrl: 'https://i.pravatar.cc/150?img=6',
        renewDate:  DateTime(2026, 4, 1),
      ),
      Subscriber(
        name: 'Jacob Jones',
        email: 'jacob.jones@example.com',
        subscriptionType: 'Monthly',
        profileImageUrl: 'https://i.pravatar.cc/150?img=7',
        renewDate:  DateTime(2026, 3, 10),
      ),
    ];

    @override
    Widget build(BuildContext context) {
      return DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            title: const Text(
              'Subscription',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            backgroundColor: Colors.white,
            elevation: 1,
            shadowColor: Colors.black.withOpacity(0.1),
            iconTheme: const IconThemeData(color: Colors.black54),
            bottom: const TabBar(
              labelColor: Colors.black87,
              unselectedLabelColor: Colors.black54,
              indicatorColor: Colors.blueAccent,
              tabs: [
                Tab(text: 'Weekly'),
                Tab(text: 'Monthly'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildSubscriberList(_weeklySubscribers),
              _buildSubscriberList(_monthlySubscribers),
            ],
          ),
        ),
      );
    }

    Widget _buildSubscriberList(List<Subscriber> subscribers) {
      if (subscribers.isEmpty) {
        return const Center(
          child: Text(
            'No subscribers in this category',
            style: TextStyle(color: Colors.black54, fontSize: 16),
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        itemCount: subscribers.length,
        itemBuilder: (context, index) {
          final subscriber = subscribers[index];
          final isSoon = subscriber.renewDate.difference(DateTime(2026, 2, 17)).inDays <= 7;

          return Card(
            elevation: 2,
            shadowColor: Colors.black.withOpacity(0.05),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              leading: CircleAvatar(
                radius: 25,
                backgroundImage: NetworkImage(subscriber.profileImageUrl),
                backgroundColor: Colors.grey.shade200,
              ),
              title: Text(
                subscriber.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                subscriber.email,
                style: const TextStyle(color: Colors.black54),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Renews ${_dateFormat.format(subscriber.renewDate)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isSoon ? Colors.redAccent.shade700 : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subscriber.subscriptionType,
                    style: TextStyle(
                      fontSize: 11,
                      color: _getColorForType(subscriber.subscriptionType).withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        separatorBuilder: (context, index) => const SizedBox(height: 12),
      );
    }

    Color _getColorForType(String type) {
      switch (type) {
        case 'Weekly':
          return const Color(0xFF2563EB); // Blue
        case 'Monthly':
          return const Color(0xFF7C3AED); // Violet
        default:
          return Colors.grey;
      }
    }
  }