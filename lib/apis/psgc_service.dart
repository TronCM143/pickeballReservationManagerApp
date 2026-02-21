import 'dart:convert';
import 'package:http/http.dart' as http;

class PSGCService {
  static const String _baseUrl = 'https://psgc.gitlab.io/api';

  static Future<List<Map<String, dynamic>>> getRegions() async {
    final res = await http.get(Uri.parse('$_baseUrl/regions.json'));
    final List list = jsonDecode(res.body);
    return List<Map<String, dynamic>>.from(list);
  }

  static Future<List<Map<String, dynamic>>> getProvinces(
      String regionCode) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/regions/$regionCode/provinces.json'),
    );
    final List list = jsonDecode(res.body);
    return List<Map<String, dynamic>>.from(list);
  }

  static Future<List<Map<String, dynamic>>> getCitiesMunicipalities(
      String provinceCode) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/provinces/$provinceCode/cities-municipalities.json'),
    );
    final List list = jsonDecode(res.body);
    return List<Map<String, dynamic>>.from(list);
  }

  static Future<List<Map<String, dynamic>>> getBarangays(
      String cityCode) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/cities-municipalities/$cityCode/barangays.json'),
    );
    final List list = jsonDecode(res.body);
    return List<Map<String, dynamic>>.from(list);
  }
}
