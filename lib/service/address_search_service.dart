import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

class AddressSearchResult {
  final LatLng position;
  final String displayName;

  const AddressSearchResult({
    required this.position,
    required this.displayName,
  });
}

class AddressSearchService {
  static const Duration _timeout = Duration(seconds: 10);

  /// Busca gratuita de endereço sem Google Places API:
  /// 1) Mobile: tenta geocoding nativo do dispositivo.
  /// 2) Web ou fallback: consulta Nominatim (OpenStreetMap).
  /// 3) Fallback secundário: consulta Photon (Komoot).
  static Future<AddressSearchResult?> searchAddress(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty) return null;

    if (!kIsWeb) {
      try {
        final locations = await locationFromAddress(query).timeout(_timeout);
        if (locations.isNotEmpty) {
          final first = locations.first;
          return AddressSearchResult(
            position: LatLng(first.latitude, first.longitude),
            displayName: query,
          );
        }
      } catch (_) {
        // Fallback para Nominatim/Photon abaixo
      }
    }

    final nominatim = await _searchNominatim(query);
    if (nominatim != null) return nominatim;

    return _searchPhoton(query);
  }

  static Future<AddressSearchResult?> _searchNominatim(String query) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'json',
        'limit': '1',
        'countrycodes': 'br',
        'accept-language': 'pt-BR',
      });
      final res = await http.get(
        uri,
        headers: const {
          'Accept': 'application/json',
          'User-Agent': 'AlertZone/1.0 (https://alertzone.rafaelleonan.com.br)',
        },
      ).timeout(_timeout);

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
          final first = Map<String, dynamic>.from(decoded.first as Map);
          final lat = double.tryParse(first['lat']?.toString() ?? '');
          final lng = double.tryParse(first['lon']?.toString() ?? '');
          if (lat != null && lng != null) {
            return AddressSearchResult(
              position: LatLng(lat, lng),
              displayName: (first['display_name'] ?? query).toString(),
            );
          }
        }
      }
    } catch (_) {
      // Fallback para Photon
    }
    return null;
  }

  static Future<AddressSearchResult?> _searchPhoton(String query) async {
    try {
      final uri = Uri.https('photon.komoot.io', '/api/', {
        'q': query,
        'limit': '1',
        'lang': 'pt',
      });
      final res = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(_timeout);

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['features'] is List) {
          final features = decoded['features'] as List;
          if (features.isNotEmpty && features.first is Map) {
            final feature = Map<String, dynamic>.from(features.first as Map);
            final geometry = feature['geometry'];
            final props = feature['properties'];
            if (geometry is Map && geometry['coordinates'] is List) {
              final coords = geometry['coordinates'] as List;
              if (coords.length >= 2) {
                final lng = (coords[0] as num?)?.toDouble();
                final lat = (coords[1] as num?)?.toDouble();
                if (lat != null && lng != null) {
                  final nameParts = <String>[];
                  if (props is Map) {
                    for (final key in ['name', 'street', 'district', 'city', 'state']) {
                      final v = props[key]?.toString().trim();
                      if (v != null && v.isNotEmpty && !nameParts.contains(v)) {
                        nameParts.add(v);
                      }
                    }
                  }
                  return AddressSearchResult(
                    position: LatLng(lat, lng),
                    displayName:
                        nameParts.isNotEmpty ? nameParts.join(', ') : query,
                  );
                }
              }
            }
          }
        }
      }
    } catch (_) {
      // Ignora erro de rede
    }
    return null;
  }

  static LatLng computeCentroid(List<LatLng> points) {
    if (points.isEmpty) {
      return const LatLng(-3.732778, -38.526944);
    }
    double sumLat = 0;
    double sumLng = 0;
    for (final p in points) {
      sumLat += p.latitude;
      sumLng += p.longitude;
    }
    return LatLng(sumLat / points.length, sumLng / points.length);
  }

  static List<Map<String, double>> toFirestorePoints(List<LatLng> points) {
    return points
        .map((p) => {'lat': p.latitude, 'lng': p.longitude})
        .toList();
  }

  static Map<String, double> toFirestorePoint(LatLng point) {
    return {'lat': point.latitude, 'lng': point.longitude};
  }

  /// Lê listas de coordenadas tanto no novo formato [{lat, lng}] quanto no legado List<GeoPoint>.
  static List<LatLng> parseLatLngList(dynamic raw) {
    if (raw is! List) return const [];
    final List<LatLng> result = [];
    for (final item in raw) {
      final parsed = parseLatLng(item);
      if (parsed != null) result.add(parsed);
    }
    return result;
  }

  static LatLng? parseLatLng(dynamic raw) {
    if (raw is GeoPoint) {
      return LatLng(raw.latitude, raw.longitude);
    }
    if (raw is Map) {
      final lat = (raw['lat'] as num?)?.toDouble();
      final lng = (raw['lng'] as num?)?.toDouble();
      if (lat != null && lng != null) {
        return LatLng(lat, lng);
      }
    }
    return null;
  }

  static String resolveGeometryType(Map<String, dynamic> data) {
    final g = (data['geometryType'] ?? '').toString().trim().toLowerCase();
    if (g == 'polygon' || g == 'bus_route' || g == 'point') return g;
    final legacyType = (data['type'] ?? '').toString().trim().toLowerCase();
    if (legacyType == 'area') return 'polygon';
    if (legacyType == 'bus_route') return 'bus_route';
    return 'point';
  }
}
