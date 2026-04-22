import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = AppConfig.apiBaseUrl;
    if (base == null || base.isEmpty) {
      throw StateError('Missing API_BASE_URL in .env');
    }

    final u = Uri.parse(base);
    return u.replace(
      path: u.path.endsWith('/') ? '${u.path.substring(0, u.path.length - 1)}$path' : '${u.path}$path',
      queryParameters: query,
    );
  }

  Future<Map<String, String>> _authHeaders() async {
    final session = Supabase.instance.client.auth.currentSession;
    final token = session?.accessToken;
    if (token == null) throw StateError('Not authenticated');
    return {
      'authorization': 'Bearer $token',
      'content-type': 'application/json',
    };
  }

  Future<void> addInboxItem({
    required String tripId,
    required String rawText,
    String source = 'paste',
  }) async {
    final res = await _http.post(
      _uri('/trips/$tripId/inbox-items'),
      headers: await _authHeaders(),
      body: jsonEncode({'rawText': rawText, 'source': source}),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError('API error ${res.statusCode}: ${res.body}');
    }
  }

  Future<List<Map<String, dynamic>>> nearbyPlaces({
    required double lat,
    required double lng,
    String? type,
    String? keyword,
  }) async {
    final query = <String, String>{
      'lat': lat.toString(),
      'lng': lng.toString(),
      // ignore: use_null_aware_elements
      if (type != null) 'type': type,
      // ignore: use_null_aware_elements
      if (keyword != null) 'keyword': keyword,
    };
    final res = await _http.get(_uri('/places/nearby', query), headers: await _authHeaders());
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError('API error ${res.statusCode}: ${res.body}');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final items = (json['items'] as List? ?? []).cast<Map<String, dynamic>>();
    return items;
  }
}

