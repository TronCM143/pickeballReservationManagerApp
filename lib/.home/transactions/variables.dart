// lib/models/reservation.dart    (recommended name)
// or lib/variables.dart if you prefer to keep that name

class Slot {
  final String date;      // e.g. "2025-02-14"
  final String startTime; // e.g. "14:00"
  final String endTime;   // e.g. "16:00"

  Slot({
    required this.date,
    required this.startTime,
    required this.endTime,
  });

  factory Slot.fromJson(Map<String, dynamic> json) {
    return Slot(
      date: json['date'] as String? ?? '',
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
    );
  }
}

class Reservation {
  final String id;
  final String firstName;
  final String lastName;
  final String gcashNumber;
  final double amount;
  final bool? isApproved;
  final DateTime createdAt;
  final List<Slot> slots;

  Reservation({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.gcashNumber,
    required this.amount,
    this.isApproved,
    required this.createdAt,
    required this.slots,
  });

  factory Reservation.fromJson(Map<String, dynamic> json) {
    return Reservation(
      id: json['id'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      gcashNumber: json['gcashNumber'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      isApproved: json['isApproved'] as bool?,
      createdAt: _parseDateTime(json['createdAt']),
      slots: (json['slots'] as List<dynamic>? ?? [])
          .map((e) => Slot.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  // ── Helper function must be here ────────────────────────────────
  static DateTime _parseDateTime(dynamic value) {
    if (value == null) {
      return DateTime.now();
    }

    // Firestore Timestamp format
    if (value is Map<String, dynamic>) {
      final seconds = value['_seconds'] as int?;
      final nanoseconds = value['_nanoseconds'] as int?;
      if (seconds != null) {
        return DateTime.fromMillisecondsSinceEpoch(
          seconds * 1000 + (nanoseconds ?? 0) ~/ 1000000,
        );
      }
    }

    // ISO string format
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        // ignore parse error
      }
    }

    return DateTime.now(); // fallback
  }
}