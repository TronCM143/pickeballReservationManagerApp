import 'package:flutter/material.dart';
import 'transactions/_transactionScreen.dart';           // adjust path if needed
import 'dashboard/calendarRenderer.dart';               // contains Calendar widget
import 'profile/menuScreen.dart';                       // ← your MenuDrawer from previous step
import 'package:day16_shopping/courts/_manageCourtScreen.dart'; // contains ManageAreasPage

class Landing extends StatefulWidget {
  const Landing({super.key});

  @override
  State<Landing> createState() => _LandingState();
}

class _LandingState extends State<Landing> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  void _goToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
    );
  }

  String get _pageTitle {
    switch (_currentIndex) {
      case 0:
        return "Reservations";
      case 1:
        return "Transactions";
      case 2:
        return "Areas";
      default:
        return "Home";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      endDrawer: const MenuDrawer(),
      endDrawerEnableOpenDragGesture: true, // allows swipe from right edge
      bottomNavigationBar: _buildShadcnNavBar(),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (i) => setState(() => _currentIndex = i),
                children: const [
                  Calendar(),
                  TransactionManageListPage(),
                  ManageAreasPage(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    const Color primaryBlue = Color(0xFF2563EB);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Animated page title
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              switchInCurve: Curves.easeOutBack,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: Text(
                _pageTitle,
                key: ValueKey(_pageTitle),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -1.0,
                  color: primaryBlue,
                ),
              ),
            ),
          ),

          // Menu button – wrapped in Builder to get Scaffold context
          Builder(
            builder: (BuildContext buttonContext) {
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Scaffold.of(buttonContext).openEndDrawer();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.menu_rounded,
                      size: 28,
                      color: primaryBlue,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildShadcnNavBar() {
    final double width = MediaQuery.of(context).size.width - 40;
    final double itemWidth = (width - 12) / 3;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Container(
        height: 80,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.black.withOpacity(0.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.8),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Animated sliding background
            AnimatedPositioned(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutBack,
              left: _currentIndex * itemWidth,
              top: 2,
              bottom: 2,
              child: Container(
                width: itemWidth,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFF2563EB).withOpacity(0.1)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2563EB).withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),

            // Navigation items
            Row(
              children: [
                _shadcnNavItem(0, Icons.calendar_today_rounded, "Reservations"),
                _shadcnNavItem(1, Icons.receipt_long_rounded, "Transactions"),
                _shadcnNavItem(2, Icons.grid_view_rounded, "Areas"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _shadcnNavItem(int index, IconData icon, String label) {
    final isActive = _currentIndex == index;
    const Color primaryBlue = Color(0xFF2563EB);

    return Expanded(
      child: GestureDetector(
        onTap: () => _goToPage(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              transform: Matrix4.translationValues(0, isActive ? -2 : 0, 0),
              child: Icon(
                icon,
                size: isActive ? 26 : 22,
                color: isActive ? primaryBlue : Colors.blueGrey.withOpacity(0.4),
                shadows: isActive
                    ? [
                        Shadow(
                          color: primaryBlue.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ]
                    : null,
              ),
            ),

            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              child: isActive
                  ? Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: AnimatedOpacity(
                        opacity: 1.0,
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: primaryBlue,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}