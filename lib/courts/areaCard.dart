import 'package:day16_shopping/courts/courtVariables.dart';
import 'package:day16_shopping/courts/functionsAndClasses.dart';
import 'package:day16_shopping/courts/loadCourtsBottomSection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AreaCard extends StatefulWidget {
  final Area area;
  final VoidCallback onEdit;
  final Future<void> Function() onRefresh;
  final Map<String, Future<List<Map<String, dynamic>>>> courtsCache;

  const AreaCard({
    required this.area,
    required this.onEdit,
    required this.onRefresh,
    required this.courtsCache,
    super.key,
  });

  @override
  State<AreaCard> createState() => _AreaCardState();
}

class _AreaCardState extends State<AreaCard> {
  // ── Theme colors ───────────────────────────────────────────────────────
  static const primaryBlue = Color(0xFF3B82F6);     // blue-500
  static const primaryBlueDark = Color(0xFF2563EB); // blue-600
  static const surfaceWhite = Color(0xFFFFFFFF);
  static const surfaceLight = Color(0xFFFAFAFC);
  static const textPrimary = Color(0xFF0F172A);     // slate-900
  static const textSecondary = Color(0xFF64748B);   // slate-500
  static const borderLight = Color(0xFFE2E8F0);     // slate-200

  void _openLocation() {
    showDialog(
      context: context,
      builder: (dialogContext) => AreaLocationDialog(
        name: widget.area.name,
        latitude: widget.area.latitude,
        longitude: widget.area.longitude,
        address: List.from(widget.area.address),
      ),
    );
  }

  String get formattedAddress {
    final addr = widget.area.address;
    if (addr.isEmpty) return "No address available";
    return addr.reversed.join(", ");
  }

  String formatToAmPm(String time) {
    try {
      final parsed = DateFormat("HH:mm").parse(time);
      return DateFormat("h:mm a").format(parsed);
    } catch (e) {
      return time;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: screenWidth * 0.94),
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: surfaceWhite,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: const Offset(5, 5),
              blurRadius: 12,
              spreadRadius: 2,
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.9),
              offset: const Offset(-5, -5),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Clickable Hero image area ───────────────────────────────
            GestureDetector(
              onTap: widget.onEdit,
              child: Stack(
                children: [
                  SizedBox(
                    height: 180,
                    width: double.infinity,
                    child: widget.area.areaImageUrl?.isNotEmpty == true
                        ? Hero(
                            tag: 'area_${widget.area.id}_image',
                            child: Image.network(
                              widget.area.areaImageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: surfaceLight,
                                child: const Icon(
                                  Icons.image_not_supported_outlined,
                                  size: 64,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                          )
                        : Container(
                            color: surfaceLight,
                            child: const Icon(
                              Icons.image_not_supported_outlined,
                              size: 64,
                              color: textSecondary,
                            ),
                          ),
                  ),

                  // Subtle gradient overlay at bottom
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 80,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.35),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Content ─────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.area.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      letterSpacing: -0.3,
                      height: 1.18,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),

                  // Opening hours
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 18,
                        color: primaryBlue,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "Open ${formatToAmPm(widget.area.openingTime)} – ${formatToAmPm(widget.area.closingTime)}",
                        style: TextStyle(
                          fontSize: 15,
                          color: textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Location pill
                  GestureDetector(
                    onTap: _openLocation,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: surfaceLight,
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: borderLight),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: primaryBlue,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              formattedAddress,
                              style: const TextStyle(
                                fontSize: 14,
                                color: textPrimary,
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Courts section ──────────────────────────────────────────────
            Expanded(
              child: LoadCourtsBottomSection(
                currentAreaId: widget.area.id,
                courtsCache: widget.courtsCache,
              ),
            ),
          ],
        ),
      ),
    );
  }
}