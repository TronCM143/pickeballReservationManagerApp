import 'package:flutter/material.dart';

class GlassDay extends StatelessWidget {
  final int day;
  final int density;
  final bool isSelected;

  const GlassDay({
    required this.day,
    required this.density,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade700),
        ),
        child: Stack(
          children: [
            // Density Fill (BOTTOM → TOP)
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: density / 100,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade600,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),

            // Day Number
            Center(
              child: Text(
                "$day",
                style: TextStyle(
                  color: isSelected ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
