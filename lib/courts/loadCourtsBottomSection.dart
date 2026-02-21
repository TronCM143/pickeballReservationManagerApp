// lib/courts/loadCourtsBottomSection.dart
import 'package:flutter/material.dart';
class LoadCourtsBottomSection extends StatelessWidget {
  final String? currentAreaId;
  final Map<String, Future<List<Map<String, dynamic>>>> courtsCache;

  const LoadCourtsBottomSection({
    super.key,
    required this.currentAreaId,
    required this.courtsCache,
  });

  @override
  Widget build(BuildContext context) {
    if (currentAreaId == null) {
      return const Center(
        child: Text(
          "Select an area above",
          style: TextStyle(
            color: Colors.grey,
            fontSize: 16,
          ),
        ),
      );
    }


    Widget _imageFallback() {
      return Container(
        width: 64,
        height: 64,
        color: Colors.grey.shade200,
        child: Icon(
          Icons.image_not_supported_outlined,
          color: Colors.grey.shade500,
          size: 28,
        ),
      );
    }

    final courtsFuture = courtsCache[currentAreaId];

    if (courtsFuture == null) {
      return const Center(child: Text("No data available"));
    }

    return FutureBuilder<List<Map<String, dynamic>>>(
      key: ValueKey(currentAreaId),
      future: courtsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              "Failed to load courts\n${snapshot.error}",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red.shade700, fontSize: 15),
            ),
          );
        }

        final courts = snapshot.data ?? [];

        if (courts.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.sports_tennis_outlined,
                  size: 48,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 12),
                Text(
                  "No courts in this area yet",
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: courts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final court = courts[index];
            final name = court['name']?.toString() ?? 'Unnamed Court';
            final status = (court['status']?.toString() ?? 'available').toLowerCase();
            final isAvailable = status == 'available';
            final imageUrl = court['imageUrl']?.toString();

            return Container(
              padding: const EdgeInsets.all(5),
            
              child: Row(
                children: [
                  // 🖼 Court image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(0),
                    child: imageUrl != null && imageUrl.isNotEmpty
                        ? Image.network(
                      imageUrl,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imageFallback(),
                    )
                        : _imageFallback(),
                  ),

                  const SizedBox(width: 12),

                  // 📝 Court info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      
                      ],
                    ),
                  ),

                  // 🏷 Status chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isAvailable
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isAvailable ? "Available" : "Unavailable",
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isAvailable
                            ? Colors.green.shade800
                            : Colors.red.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            );

          },
        );
      },
    );
  }
}