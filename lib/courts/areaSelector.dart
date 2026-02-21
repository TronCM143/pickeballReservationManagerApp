import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:latlong2/latlong.dart' as latlong;
import 'package:google_maps_flutter/google_maps_flutter.dart';


class AreaSelector extends StatefulWidget {
  const AreaSelector({super.key});

  @override
  State<AreaSelector> createState() => _AreaSelectorState();
}

class _AreaSelectorState extends State<AreaSelector> {
  GoogleMapController? _mapController;
  LatLng _selectedLatLng = const LatLng(14.5995, 120.9842); // Manila default
  Marker? _marker;
  bool _loading = false;

  final _searchCtrl = TextEditingController();

  String get _googleKey => dotenv.env['GOOGLE_MAPS_API_KEY']!;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────
  // SEARCH (Places Text Search)
  // ─────────────────────────────────────────
  Future<void> _searchPlace(String query) async {
    if (query.isEmpty) return;

    final uri = Uri.parse(
      "https://maps.googleapis.com/maps/api/place/textsearch/json"
          "?query=${Uri.encodeComponent(query)}"
          "&region=ph"
          "&key=$_googleKey",
    );

    final res = await http.get(uri);
    final data = jsonDecode(res.body);

    if (data['results'] == null || data['results'].isEmpty) return;

    final loc = data['results'][0]['geometry']['location'];
    final latLng = LatLng(loc['lat'], loc['lng']);

    _moveTo(latLng);
  }

  // ─────────────────────────────────────────
  // MAP MOVE
  // ─────────────────────────────────────────
  void _moveTo(LatLng latLng) {
    setState(() {
      _selectedLatLng = latLng;
      _marker = Marker(
        markerId: const MarkerId("selected"),
        position: latLng,
      );
    });

    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(latLng, 17),
    );
  }

  // ─────────────────────────────────────────
  // REVERSE GEOCODE
  // ─────────────────────────────────────────
  Future<Map<String, dynamic>> _reverseGeocode(LatLng latLng) async {
    final uri = Uri.parse(
      "https://maps.googleapis.com/maps/api/geocode/json"
          "?latlng=${latLng.latitude},${latLng.longitude}"
          "&key=$_googleKey",
    );

    final res = await http.get(uri);
    final data = jsonDecode(res.body);

    if (data['results'] == null || data['results'].isEmpty) {
      throw Exception("No address found");
    }

    final result = data['results'][0];
    final components = result['address_components'];

    String getComp(String type) {
      for (final c in components) {
        if ((c['types'] as List).contains(type)) {
          return c['long_name'] ?? '';
        }
      }
      return '';
    }


    return {
      "fullAddress": result['formatted_address'],
      "addressMap": {
        "street": getComp('route'),
        "barangay": getComp('sublocality') != ''
            ? getComp('sublocality')
            : getComp('sublocality_level_1'),
        "city": getComp('locality'),
        "province": getComp('administrative_area_level_2'),
        "region": getComp('administrative_area_level_1'),
      }
    };
  }

  // ─────────────────────────────────────────
  // CONFIRM
  // ─────────────────────────────────────────
  Future<void> _confirm() async {
    setState(() => _loading = true);

    try {
      final geo = await _reverseGeocode(_selectedLatLng);

      if (!mounted) return;

      Navigator.pop(context, {
        "location": latlong.LatLng(
          _selectedLatLng.latitude,
          _selectedLatLng.longitude,
        ),
        "fullAddress": geo['fullAddress'],
        "addressMap": geo['addressMap'],
      });

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to get address")),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─────────────────────────────────────────
  // UI
  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchCtrl,
          decoration: const InputDecoration(
            hintText: "Search location",
            border: InputBorder.none,
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: _searchPlace,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _searchPlace(_searchCtrl.text),
          )
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _selectedLatLng,
              zoom: 14,
            ),
            onMapCreated: (c) => _mapController = c,
            markers: _marker != null ? {_marker!} : {},
            onTap: _moveTo,
            myLocationButtonEnabled: true,
            myLocationEnabled: true,
          ),

          Positioned(
            bottom: 20,
            left: 80,
            right: 80,
            child: ElevatedButton(
              onPressed: _loading ? null : _confirm,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 0, 125, 209),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Confirm Location"),
            ),
          )
        ],
      ),
    );
  }
}
