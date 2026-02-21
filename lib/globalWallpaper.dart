// widgets/app_background.dart
import 'package:flutter/material.dart';

class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: NetworkImage(
            "https://images.pexels.com/photos/7130533/pexels-photo-7130533.jpeg",
          ),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        // Optional soft overlay for readability (very shadcn-like)
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.88),
        ),
        child: child,
      ),
    );
  }
}
