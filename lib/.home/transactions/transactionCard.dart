import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'variables.dart'; // Reservation & Slot models

class TransactionCard extends StatefulWidget {
  final Reservation tx;
  final String formattedDate;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const TransactionCard({
    super.key,
    required this.tx,
    required this.formattedDate,
    required this.onApprove,
    required this.onReject,
  });

  @override
  State<TransactionCard> createState() => _TransactionCardState();
}

class _TransactionCardState extends State<TransactionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutQuint),
    );

    Future.delayed(const Duration(milliseconds: 80), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _statusColor() {
    final approved = widget.tx.isApproved;
    if (approved == true) {
      return const Color(0xFF10B981); // green-500
    }
    if (approved == false) {
      return const Color(0xEF4444); // red-500
    }
    return const Color(0xFFD97706); // amber-600 (pending)
  }

  String _statusLabel() {
    final approved = widget.tx.isApproved;
    if (approved == null) return "Pending";
    if (approved == true) return "Approved";
    return "Rejected";
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor();
    final statusLabel = _statusLabel();
    final isPending = widget.tx.isApproved == null;

    return FadeTransition(
      opacity: _fade,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.hardEdge,
          child: InkWell(
            onTap: () {
              // TODO: open detail view / receipt if needed
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + Status
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "${widget.tx.lastName}, ${widget.tx.firstName}",
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                                color: Color(0xFF111827),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.formattedDate,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),

                    ],
                  ),

                  const SizedBox(height: 16),

                  // Payment & GCash
                  Row(
                    children: [
                      _MiniInfo(
                        icon: Icons.payments_outlined,
                        value: "₱${widget.tx.amount.toStringAsFixed(0)}",
                        color: const Color(0xFF059669),
                      ),
                      const SizedBox(width: 24),
                      _MiniInfo(
                        icon: Icons.phone_android,
                        value: widget.tx.gcashNumber,
                        color: const Color(0xFF2563EB),
                      ),
                    ],
                  ),

                  // Slots
                  if (widget.tx.slots.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      "Booked Slots",
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...widget.tx.slots.map((slot) => _SlotLine(slot)),
                  ],

                  // Approve / Reject buttons – only for pending
                  if (isPending) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _CompactButton(
                            label: "Reject",
                            onTap: widget.onReject,
                            isDestructive: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _CompactButton(
                            label: "Approve",
                            onTap: widget.onApprove,
                            isPrimary: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class _MiniInfo extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;

  const _MiniInfo({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

Widget _SlotLine(Slot slot) {
  final date = DateTime.tryParse(slot.date) ?? DateTime.now();
  final dateStr = DateFormat("MMM d, yyyy").format(date);

  return Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(Icons.access_time_rounded, size: 15, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            "$dateStr  •  ${slot.startTime} – ${slot.endTime}",
            style: const TextStyle(
              fontSize: 13.5,
              color: Color(0xFF4B5563),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

class _CompactButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;
  final bool isDestructive;

  const _CompactButton({
    required this.label,
    required this.onTap,
    this.isPrimary = false,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isPrimary
        ? const Color(0xFF059669)
        : isDestructive
        ? Colors.red.shade50
        : Colors.grey.shade100;

    final textColor = isPrimary
        ? Colors.white
        : isDestructive
        ? Colors.red.shade700
        : Colors.grey.shade800;

    final border = isPrimary || isDestructive ? null : Border.all(color: Colors.grey.shade300);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: border,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
            ),
          ),
        ),
      ),
    );
  }
}