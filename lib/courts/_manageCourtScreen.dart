import 'dart:convert';
import 'package:day16_shopping/courts/areaCard.dart';
import 'package:day16_shopping/courts/headerMiniDashBoard.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:day16_shopping/courts/manageCourtFunctions/functions.dart';
import 'manageCourtFunctions/emptyState.dart';
import 'package:day16_shopping/courts/addingArea.dart';
import 'package:day16_shopping/courts/courtVariables.dart';
import 'package:carousel_slider/carousel_slider.dart';

class ManageAreasPage extends StatefulWidget {
  const ManageAreasPage({super.key});

  @override
  State<ManageAreasPage> createState() => _ManageAreasPageState();
}

class _ManageAreasPageState extends State<ManageAreasPage> with AutomaticKeepAliveClientMixin{
  late Future<List<Area>> _areasFuture;
  final Map<String, Future<List<Map<String, dynamic>>>> _courtsCache = {};
  String? _currentAreaId;
  final CarouselSliderController _carouselController =
      CarouselSliderController();

  @override
  bool get wantKeepAlive => true;
  void initState() {
    super.initState();
    _areasFuture = getFullAreaData().then((areas) {
      if (areas.isNotEmpty) {
        _currentAreaId = areas[0].id;
        _cacheCourts(areas[0].id); // preload first
      }
      return areas;
    });
  }

  void _cacheCourts(String areaId) {
    _courtsCache.putIfAbsent(areaId, () => _fetchAreaCourts(areaId));
  }

  Future<List<Map<String, dynamic>>> _fetchAreaCourts(String areaId) async {
    debugPrint("🎾 Fetching courts for areaId: $areaId");

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("admin_access");
      if (token == null) throw Exception("No auth token");

      final url = Uri.parse(
          "${dotenv.env['BACKEND_URL']}/api/manager/courts/?areaId=$areaId");

      debugPrint("🌐 Request URL: $url");

      final response = await http.get(
        url,
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      final previewLength =
          response.body.length > 200 ? 200 : response.body.length;

      debugPrint(
        "📡 Status: ${response.statusCode} | Body: ${response.body.substring(0, previewLength)}...",
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.whereType<Map<String, dynamic>>().toList();
        }
        throw Exception("Unexpected response format");
      }

      throw Exception("Failed to load courts (${response.statusCode})");
    } catch (e, stack) {
      debugPrint("💥 Error fetching courts: $e\n$stack");
      rethrow;
    }
  }

  Future<void> _showAddAreaDialog({Area? area}) async {
    final saved = await AddAreaDialog.show(context, existingArea: area);
    if (saved == true && mounted) {
      _refreshData();
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _areasFuture = getFullAreaData();
      _courtsCache.clear();
      _currentAreaId = null;
    });

    final areas = await _areasFuture;
    if (areas.isNotEmpty && mounted) {
      setState(() {
        _currentAreaId = areas[0].id;
        _cacheCourts(areas[0].id);
      });
    }
  }

  Widget _buildCenteredAddButton() {
    const Color accentBlue = Color(0xFF3B82F6);
    const Color accentDark =
        Color(0xFF1E40AF);
    const Color surface = Color(0xFFF0F4FF);

    return GestureDetector(
      onTap: _showAddAreaDialog,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        // Increased width for a "commanding" presence
        width: 220,
        height: 64,
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(
              20), // Rounded rectangle rather than full pill
          border: Border.all(
            color: Colors.white.withOpacity(0.5),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Larger Icon
            Container(
              padding: const EdgeInsets.only(),
              decoration: BoxDecoration(
                color: accentBlue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 32,
                color: accentBlue,
              ),
            ),
            const SizedBox(width: 16),
            // Bold, large text
            Text(
              "ADD AREA",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800, // Extra bold for "Big" feel
                color: accentDark,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

 
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        actions: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: _buildCenteredAddButton(),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 10,),
          const DashboardSummary(),
          Expanded(
            child: FutureBuilder<List<Area>>(
              future: _areasFuture,
              builder: (context, areasSnapshot) {
                if (areasSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (areasSnapshot.hasError) {
                  return Center(child: Text("Error: ${areasSnapshot.error}"));
                }

                final areas = areasSnapshot.data ?? [];

                if (areas.isEmpty) {
                  return EmptyState(onAdd: () => _showAddAreaDialog());
                }

                return RefreshIndicator(
                  onRefresh: _refreshData,
                  child: CustomScrollView(
                    slivers: [
                      // carousel part in ManageAreasPage → build method
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: MediaQuery.of(context).size.height *
                              0.60, // ← slightly taller is often better with peek
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 0), // no extra outer padding needed
                            child: CarouselSlider.builder(
                              carouselController: _carouselController,
                              itemCount: areas.length,
                              itemBuilder: (context, index, realIndex) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal:
                                          8), // ← key: space between cards + peek effect
                                  child: AreaCard(
                                    area: areas[index],
                                    onEdit: () =>
                                        _showAddAreaDialog(area: areas[index]),
                                    onRefresh: _refreshData,
                                    courtsCache: _courtsCache,
                                  ),
                                );
                              },
                              options: CarouselOptions(
                                height:
                                    MediaQuery.of(context).size.height * 0.50,
                                viewportFraction:
                                    0.70, // ← most important change: 0.80–0.88 gives nice peek
                                enlargeCenterPage: true,
                                enlargeFactor:
                                    0.30, // slightly stronger enlarge for better focus
                                enableInfiniteScroll: areas.length > 1,
                                scrollPhysics: const BouncingScrollPhysics(),
                                padEnds:
                                    true, // helps with symmetric peek on first/last item
                                onPageChanged: (index, reason) {
                                  final newAreaId = areas[index].id;
                                  if (newAreaId != _currentAreaId) {
                                    setState(() => _currentAreaId = newAreaId);
                                    _cacheCourts(newAreaId);
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                            height: MediaQuery.of(context).padding.bottom + 32),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
