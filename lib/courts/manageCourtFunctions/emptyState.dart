import 'package:day16_shopping/courts/_manageCourtScreen.dart';
import 'package:day16_shopping/courts/manageCourtFunctions/appCOlors.dart';
import 'package:flutter/material.dart';

class EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.maps_home_work_outlined,
                size: 64, color: AppColors.primary),
          ),
          const SizedBox(height: 24),
          const Text("No Areas Created",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),

          const Text(
            "Start by adding a location to manage\nyour courts and bookings.",
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        //  const SizedBox(height: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: onAdd,
            child: const Text("Add First Area"),
          ),
        ],
      ),
    );
  }
}
