import 'dart:convert';
import 'variables.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'reservationList.dart'; // Adjust if needed

// ── Theme colors ────────────────────────────────────────────────────────
const Color primaryBlue    = Color(0xFF3B82F6);     // blue-500
const Color primaryDark    = Color(0xFF2563EB);     // blue-600
const Color surfaceWhite   = Colors.white;
const Color surfaceLight   = Color(0xFFF8FAFC);     // very light gray-blue
const Color textPrimary    = Color(0xFF0F172A);     // dark slate
const Color textSecondary  = Color(0xFF64748B);     // medium gray
const Color borderLight    = Color(0xFFE2E8F0);     // light border

class Calendar extends StatefulWidget {
  final void Function(String? date)? onDateSelect;

  const Calendar({
    super.key,
    this.onDateSelect,
  });

  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar>
    with AutomaticKeepAliveClientMixin {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _selectedDateStr;
  Map<String, int> densityMap = {};
  ReservationFilter _filter = ReservationFilter.today;

  late ScrollController _scrollController;
  bool _isCalendarExpanded = false;

static const double kCollapsedHeight         = 64.0;
static const double kCalendarPaddingVertical = 24.0;   // ← matches Padding(all: 12) → 12 top + 12 bottom
static const double kHeaderAndWeekdaysHeight = 100.0;  // ← realistic starting point (was 60 → way too small)
static const double kRowHeight               = 52.0;   // ← default value of TableCalendar

double get _estimatedCalendarContentHeight {
  final weeks = _calculateWeekCount(_focusedDay);
  return kHeaderAndWeekdaysHeight + (weeks * kRowHeight);
}


int _calculateWeekCount(DateTime monthFocused) {
  final first = DateTime(monthFocused.year, monthFocused.month, 1);
  final last  = DateTime(monthFocused.year, monthFocused.month + 1, 0);

  final startWeekday = first.weekday;           // 1=Mon ... 7=Sun
  final daysInMonth  = last.day;

  final leadingCells = startWeekday - 1;        // cells before day 1
  final totalCells   = daysInMonth + leadingCells;

  return (totalCells / 7).ceil();               // 5 or 6 (rarely 4 or 7)
}

  double get _expandedHeight {
    return kCollapsedHeight +
        _estimatedCalendarContentHeight +
        kCalendarPaddingVertical;
  }

  @override
  void initState() {
    super.initState();
 
    _selectedDay = DateTime.now();
    _scrollController = ScrollController()
      ..addListener(() {
       final bool currentlyExpanded =
        _scrollController.offset < _expandedHeight * 0.4;
    if (currentlyExpanded != _isCalendarExpanded) {
      setState(() => _isCalendarExpanded = currentlyExpanded);
    }
      });

    _fetchCalendarDensity();

    // Start with calendar hidden (app bar collapsed)
    WidgetsBinding.instance.addPostFrameCallback((_) {


    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleCalendarVisibility() {
  final double current = _scrollController.offset;
  final double half = _expandedHeight * 0.45; // or 0.5

  final double target = (current < half) ? _expandedHeight : 0.0;

  _scrollController.animateTo(
    target,
    duration: const Duration(milliseconds: 380),
    curve: Curves.easeInOutCubic,
  );
}

  String _formatDate(DateTime date) {
    return "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  Future<void> _fetchCalendarDensity() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("admin_access");
    if (token == null) return;

    try {
      final res = await http.get(
        Uri.parse("${dotenv.env['BACKEND_URL']}/api/manager/calendar-density/"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (!mounted) return;

      if (res.statusCode != 200 || res.body.isEmpty) {
        setState(() => densityMap = {});
        return;
      }

      final decoded = jsonDecode(res.body);

      if (decoded is! List) {
        setState(() => densityMap = {});
        return;
      }

      setState(() {
        densityMap = {
          for (final d in decoded)
            if (d is Map && d["date"] != null && d["percentage"] != null)
              d["date"].toString(): (d["percentage"] as num).toInt(),
        };
      });
    } catch (e) {
      if (mounted) {
        setState(() => densityMap = {});
      }
    }
  }

  void _onDateSelected(DateTime? date, DateTime focusedDay) {
    if (date == null) return;

    setState(() {
      _focusedDay = focusedDay;
      _selectedDay = date;
      _filter = ReservationFilter.today;
    });

    widget.onDateSelect?.call(_formatDate(date));
  }

  Widget _filterDropdown() {
    return Theme(
      data: Theme.of(context).copyWith(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        canvasColor: Colors.white,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ReservationFilter>(
          value: _filter,
          focusColor: Colors.transparent,
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(8),
          elevation: 1,
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 10,
          ),
          selectedItemBuilder: (context) {
            return ReservationFilter.values.map((e) {
              return Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _label(e),
                  style: const TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              );
            }).toList();
          },
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _filter = value;
              _selectedDay ??= DateTime.now();
            });
          },
          items: ReservationFilter.values.map((e) {
            return DropdownMenuItem(
              value: e,
              child: Text(
                _label(e),
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black87,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  String _label(ReservationFilter f) {
    switch (f) {
      case ReservationFilter.all:
        return "All Reservations";
      case ReservationFilter.today:
        return "Today";
      case ReservationFilter.week:
        return "This Week";
      case ReservationFilter.month:
        return "This Month";
    }
  }
@override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: surfaceLight,
      body: NestedScrollView(
        controller: _scrollController,
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              backgroundColor: surfaceWhite,
              elevation: 0,
              pinned: true,
              floating: true,
              snap: true,
              collapsedHeight: kCollapsedHeight,
              expandedHeight: _expandedHeight,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              title: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Text(
                      "Schedules",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Spacer(),
                    _filterDropdown(),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Icon(
                          _isCalendarExpanded ? Icons.keyboard_arrow_up_rounded : Icons.calendar_today_rounded,
                          key: ValueKey(_isCalendarExpanded),
                          color: primaryBlue,
                          size: 26,
                        ),
                      ),
                      onPressed: _toggleCalendarVisibility,
                    ),
                  ],
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: _buildCalendarContainer(),
              ),
            ),
          ];
        },
        body: Container(
          decoration: BoxDecoration(
            color: surfaceWhite,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: ReservationList(
            selectedDate: _selectedDay,
            filter: _filter,
          ),
        ),
      ),
    );
  }
Widget _buildCalendarContainer() {
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 36, 16, 16), // reduce bottom padding
    child: Container(
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            offset: const Offset(4, 4),
            blurRadius: 16,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.9),
            offset: const Offset(-4, -4),
            blurRadius: 16,
            spreadRadius: 1,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        calendarFormat: CalendarFormat.month,

        // 🔥 THIS FIXES OVERFLOW
        shouldFillViewport: false,

        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        onDaySelected: _onDateSelected,
        onPageChanged: (focusedDay) {
          setState(() => _focusedDay = focusedDay);
          _fetchCalendarDensity();
        },
        headerStyle: HeaderStyle(
          titleCentered: true,
          formatButtonVisible: false,
          titleTextStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: primaryDark,
          ),
          leftChevronIcon: Icon(Icons.chevron_left_rounded, color: primaryBlue),
          rightChevronIcon: Icon(Icons.chevron_right_rounded, color: primaryBlue),
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          todayDecoration: BoxDecoration(
            color: primaryBlue.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          todayTextStyle: TextStyle(
            color: primaryDark,
            fontWeight: FontWeight.w600,
          ),
          selectedDecoration: BoxDecoration(
            color: primaryBlue,
            shape: BoxShape.circle,
          ),
          selectedTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
          weekendTextStyle: TextStyle(color: textSecondary),
          defaultTextStyle: TextStyle(color: textPrimary),
        ),
        calendarBuilders: calendarBuilders(),
      ),
    ),
  );
}

CalendarBuilders calendarBuilders() {
    return CalendarBuilders(
      defaultBuilder: (context, day, focusedDay) {
        final key = _formatDate(day);
        final density = densityMap[key] ?? 0;

        if (density == 0) {
          return Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: textPrimary,
              ),
            ),
          );
        }

        final bool isFull = density >= 100;
        double fillLevel = (density / 100).clamp(0.15, 1.0);

  final Color barColor = isFull
    ? Colors.redAccent.withOpacity(0.65)
    : primaryBlue.withOpacity(0.5 + (fillLevel * 0.3));

        return Container(
          margin: const EdgeInsets.all(6),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  height: 48 * fillLevel,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [barColor.withOpacity(0.9), barColor],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: barColor.withOpacity(0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Center(
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isFull ? Colors.white : textPrimary,
                    shadows: isFull
                        ? [Shadow(color: Colors.black45, blurRadius: 4)]
                        : null,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}
