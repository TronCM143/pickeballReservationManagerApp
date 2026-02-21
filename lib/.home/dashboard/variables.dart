enum ReservationFilter { all, today, week, month }

class ReservationItem {
  final String id;              // slotId
  final String reservationId;   // real reservation ID
  final String date;
  final String startTime;
  final String endTime;
  final String firstName;
  final String lastName;
  final String courtName;

  const ReservationItem({
    required this.id,
    required this.reservationId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.firstName,
    required this.lastName,
    required this.courtName,
  });

  factory ReservationItem.fromJson(Map<String, dynamic> json) {
    String safeStr(dynamic v, [String fb = '']) =>
        v == null ? fb : v.toString().trim();

    // 🔑 SLOT ID (list identity)
    final slotId = json['id'];
    if (slotId == null || slotId.toString().isEmpty) {
      throw Exception("❌ Missing slot id. JSON: $json");
    }

    // 🔑 REAL RESERVATION ID (detail API)
    final reservationId = json['reservationId'];
    if (reservationId == null || reservationId.toString().isEmpty) {
      throw Exception("❌ Missing reservationId. JSON: $json");
    }

    return ReservationItem(
      id: slotId.toString(),                    // slot ID (list key)
      reservationId: reservationId.toString(), // ✅ correct
      date: safeStr(json['date']),
      startTime: safeStr(json['startTime']),
      endTime: safeStr(json['endTime']),
      firstName: safeStr(json['firstName'], 'Unknown'),
      lastName: safeStr(json['lastName'], ''),
      courtName: safeStr(
        json['courtName'] ??
            (json['courtId'] != null
                ? 'Court ${json['courtId']}'
                : 'Court'),
      ),
    );
  }



  @override
  String toString() {
    return 'ReservationItem('
        'slotId: $id, '
        'reservationId: $reservationId, '
        'date: $date, '
        'time: $startTime–$endTime, '
        'client: $firstName $lastName, '
        'court: $courtName'
        ')';
  }

  // ✅ identity by SLOT (list item identity)
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is ReservationItem &&
              runtimeType == other.runtimeType &&
              id == other.id;

  @override
  int get hashCode => id.hashCode;
}
