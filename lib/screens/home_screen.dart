import 'package:alertzone/service/address_search_service.dart';
import 'package:alertzone/theme/app_colors.dart';
import 'package:alertzone/theme/map_styles.dart';
import 'package:alertzone/theme/theme_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';

enum _MapFilterMode { all, places, bus }

enum _DrawMode { none, polygon, busRoute }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  GoogleMapController? mapController;

  static const LatLng _fortalezaLocation = LatLng(-3.732778, -38.526944);
  static const CameraPosition _initialCameraPosition = CameraPosition(
    target: _fortalezaLocation,
    zoom: 12.0,
  );
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _busFilterController = TextEditingController();

  LatLng? _currentPosition;
  Marker? _myLocationMarker;
  bool _isSearchingAddress = false;

  // Filtro flutuante no mapa
  _MapFilterMode _filterMode = _MapFilterMode.all;
  String _busLineQuery = '';

  // Modo interativo de desenho (polígono ou linha de ônibus)
  _DrawMode _drawMode = _DrawMode.none;
  final List<LatLng> _draftPoints = [];
  String _draftBusDirection = 'outbound'; // 'outbound' | 'return'
  bool _pickingBusIncidentPoint = false;
  LatLng? _draftIncidentPoint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    themeController.addListener(_onThemeChanged);
    _determinePosition();
  }

  @override
  void dispose() {
    themeController.removeListener(_onThemeChanged);
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _busFilterController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangePlatformBrightness() {
    super.didChangePlatformBrightness();
    if (themeController.themeMode == ThemeMode.system && mounted) {
      setState(() {});
    }
  }

  Future<void> _determinePosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setFortalezaAsDefault();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _setFortalezaAsDefault();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final newPosition = LatLng(position.latitude, position.longitude);

      if (!mounted) return;
      setState(() {
        _currentPosition = newPosition;
        _myLocationMarker = Marker(
          markerId: const MarkerId('myLocation'),
          position: newPosition,
          infoWindow: const InfoWindow(title: 'Você está aqui!'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        );
      });
      mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(newPosition, 15.0),
      );
    } catch (_) {
      _setFortalezaAsDefault();
    }
  }

  void _setFortalezaAsDefault() {
    if (!mounted) return;
    setState(() {
      _currentPosition = _fortalezaLocation;
    });
    mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(_fortalezaLocation, 12.0),
    );
  }

  Future<void> _handleAddressSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty || _isSearchingAddress) return;
    FocusScope.of(context).unfocus();

    setState(() => _isSearchingAddress = true);
    final result = await AddressSearchService.searchAddress(query);
    if (!mounted) return;
    setState(() => _isSearchingAddress = false);

    if (result != null) {
      mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(result.position, 16.0),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Endereço não encontrado. Tente incluir bairro ou cidade.'),
        ),
      );
    }
  }

  void _startDrawMode(_DrawMode mode) {
    setState(() {
      _drawMode = mode;
      _draftPoints.clear();
      _draftIncidentPoint = null;
      _pickingBusIncidentPoint = false;
      _draftBusDirection = 'outbound';
    });
  }

  void _cancelDrawMode() {
    setState(() {
      _drawMode = _DrawMode.none;
      _draftPoints.clear();
      _draftIncidentPoint = null;
      _pickingBusIncidentPoint = false;
    });
  }

  void _onMapTapped(LatLng latLng) {
    if (_drawMode == _DrawMode.none) return;

    setState(() {
      if (_drawMode == _DrawMode.polygon) {
        _draftPoints.add(latLng);
      } else if (_drawMode == _DrawMode.busRoute) {
        if (_pickingBusIncidentPoint) {
          _draftIncidentPoint = latLng;
          _pickingBusIncidentPoint = false;
        } else {
          _draftPoints.add(latLng);
        }
      }
    });
  }

  void _confirmDrawnGeometry() {
    if (_drawMode == _DrawMode.polygon && _draftPoints.length >= 3) {
      final pointsCopy = List<LatLng>.from(_draftPoints);
      final centroid = AddressSearchService.computeCentroid(pointsCopy);
      _cancelDrawMode();
      context.goNamed(
        'form',
        extra: {
          'initialGeometryType': 'polygon',
          'initialPolygonPoints': pointsCopy,
          'initialCoordinates': centroid,
        },
      );
    } else if (_drawMode == _DrawMode.busRoute && _draftPoints.length >= 2) {
      final routeCopy = List<LatLng>.from(_draftPoints);
      final incident = _draftIncidentPoint ?? routeCopy.last;
      final direction = _draftBusDirection;
      _cancelDrawMode();
      context.goNamed(
        'form',
        extra: {
          'initialGeometryType': 'bus_route',
          'initialRoutePoints': routeCopy,
          'initialIncidentPoint': incident,
          'initialBusDirection': direction,
          'initialCoordinates': incident,
        },
      );
    }
  }

  bool _isPointInPolygon(LatLng point, List<LatLng> polygon) {
    if (polygon.length < 3) return false;
    bool isInside = false;
    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final vertexI = polygon[i];
      final vertexJ = polygon[j];
      final intersect =
          ((vertexI.longitude > point.longitude) !=
                  (vertexJ.longitude > point.longitude)) &&
              (point.latitude <
                  (vertexJ.latitude - vertexI.latitude) *
                          (point.longitude - vertexI.longitude) /
                          (vertexJ.longitude - vertexI.longitude) +
                      vertexI.latitude);
      if (intersect) isInside = !isInside;
    }
    return isInside;
  }

  Future<List<Map<String, dynamic>>> _fetchAllPointOccurrences() async {
    final querySnapshot = await _firestore.collection('map_markers').get();
    return querySnapshot.docs
        .map((doc) => doc.data())
        .where((d) => AddressSearchService.resolveGeometryType(d) == 'point')
        .toList();
  }

  Occurrence _convertSingleOccurrence(Map<String, dynamic> firestoreData) {
    final rawDetails = firestoreData['occurrenceDetails'];
    final details = rawDetails is Map
        ? Map<String, dynamic>.from(rawDetails)
        : <String, dynamic>{};

    DateTime? fullDateTime;
    if (details['fullDateTime'] is Timestamp) {
      fullDateTime = (details['fullDateTime'] as Timestamp).toDate();
    }

    final busLine =
        (firestoreData['busLine'] ?? details['busLine'])?.toString();
    final busDirection = firestoreData['busDirection']?.toString();

    return Occurrence(
      date: fullDateTime != null
          ? DateFormat('dd/MM/yyyy').format(fullDateTime)
          : 'N/A',
      time: fullDateTime != null
          ? DateFormat('HH:mm').format(fullDateTime)
          : 'N/A',
      hasBo: details['hasBo'] == true,
      description: (details['description'] ??
              firestoreData['description'] ??
              'Sem descrição.')
          .toString(),
      busLine: (busLine != null && busLine.trim().isNotEmpty) ? busLine : null,
      busDirection: busDirection,
      cep: (firestoreData['cep'] ?? 'Não Informado').toString(),
      street: (firestoreData['street'] ?? 'Não Informado').toString(),
      number: (firestoreData['number'] ?? '').toString(),
      neighborhood:
          (firestoreData['neighborhood'] ?? 'Não Informado').toString(),
      city: (firestoreData['city'] ?? 'Não Informado').toString(),
      state: (firestoreData['state'] ?? 'NI').toString(),
    );
  }

  Occurrence _convertAreaDescriptionToOccurrence(
    Map<String, dynamic> firestoreData,
  ) {
    final rawDetails = firestoreData['occurrenceDetails'];
    final details = rawDetails is Map
        ? Map<String, dynamic>.from(rawDetails)
        : <String, dynamic>{};
    final description = (details['description'] ??
            firestoreData['description'] ??
            'Área de risco demarcada no mapa.')
        .toString();

    DateTime? fullDateTime;
    if (details['fullDateTime'] is Timestamp) {
      fullDateTime = (details['fullDateTime'] as Timestamp).toDate();
    }

    return Occurrence(
      date: fullDateTime != null
          ? DateFormat('dd/MM/yyyy').format(fullDateTime)
          : 'N/A',
      time: fullDateTime != null
          ? DateFormat('HH:mm').format(fullDateTime)
          : 'N/A',
      hasBo: details['hasBo'] == true,
      description: description,
      busLine: null,
      busDirection: null,
      cep: (firestoreData['cep'] ?? 'Não Informado').toString(),
      street: (firestoreData['street'] ??
              firestoreData['title'] ??
              'Área de Atenção')
          .toString(),
      number: '',
      neighborhood:
          (firestoreData['neighborhood'] ?? 'Não Informado').toString(),
      city: (firestoreData['city'] ?? 'Não Informado').toString(),
      state: (firestoreData['state'] ?? 'NI').toString(),
    );
  }

  Future<void> _showDetailsModal(String itemId) async {
    final doc = await _firestore.collection('map_markers').doc(itemId).get();
    if (!doc.exists || !mounted) return;
    final data = doc.data()!;
    final geometryType = AddressSearchService.resolveGeometryType(data);

    final List<Occurrence> occurrences = [];
    final String title = (data['title'] ?? 'Detalhes da Ocorrência').toString();
    final String addressFull =
        (data['addressFull'] ?? 'Local demarcado no mapa').toString();

    if (geometryType == 'polygon') {
      final List<LatLng> areaPolygon =
          AddressSearchService.parseLatLngList(data['polygonPoints']).isNotEmpty
              ? AddressSearchService.parseLatLngList(data['polygonPoints'])
              : AddressSearchService.parseLatLngList(data['coordinates']);

      occurrences.add(_convertAreaDescriptionToOccurrence(data));

      if (areaPolygon.length >= 3) {
        final allPoints = await _fetchAllPointOccurrences();
        for (final pointData in allPoints) {
          final pos = AddressSearchService.parseLatLng(pointData['coordinates']) ??
              (pointData['lat'] != null && pointData['lng'] != null
                  ? LatLng(
                      (pointData['lat'] as num).toDouble(),
                      (pointData['lng'] as num).toDouble(),
                    )
                  : null);
          if (pos != null && _isPointInPolygon(pos, areaPolygon)) {
            occurrences.add(_convertSingleOccurrence(pointData));
          }
        }
      }
    } else {
      occurrences.add(_convertSingleOccurrence(data));
    }

    if (!mounted) return;
    _onMapItemTapped(
      MapItemData(
        id: itemId,
        title: title,
        addressFull: addressFull,
        geometryType: geometryType,
        occurrences: occurrences,
      ),
    );
  }

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
    if (_currentPosition != null) {
      final zoom = (_currentPosition == _fortalezaLocation) ? 12.0 : 15.0;
      controller.animateCamera(
        CameraUpdate.newLatLngZoom(_currentPosition!, zoom),
      );
    }
  }

  void _onMapItemTapped(MapItemData data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return _buildOccurrencesBottomSheet(context, data);
      },
    );
  }

  Widget _buildOccurrencesBottomSheet(BuildContext context, MapItemData data) {
    final Occurrence mainOccurrence = data.occurrences.first;
    final colorScheme = Theme.of(context).colorScheme;
    final double bottomInset = MediaQuery.of(context).viewPadding.bottom;

    String displayAddress = mainOccurrence.street;
    if (mainOccurrence.number.isNotEmpty) {
      displayAddress += ', N° ${mainOccurrence.number}';
    }
    if (mainOccurrence.neighborhood.isNotEmpty &&
        mainOccurrence.neighborhood != 'Não Informado') {
      displayAddress += ', ${mainOccurrence.neighborhood}';
    }

    final String cityStateCep =
        '${mainOccurrence.city} - ${mainOccurrence.state} / CEP: ${mainOccurrence.cep}';

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                data.title,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '📍 Endereço / Região',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                displayAddress,
                style: TextStyle(fontSize: 15, color: colorScheme.onSurface),
              ),
              if (mainOccurrence.city != 'Não Informado')
                Text(
                  cityStateCep,
                  style: TextStyle(fontSize: 14, color: colorScheme.onSurfaceVariant),
                ),
              const SizedBox(height: 20),
              Text(
                '🚨 Ocorrências (${data.occurrences.length})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              ...data.occurrences
                  .map((occurrence) => _buildOccurrenceCard(context, occurrence)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOccurrenceCard(BuildContext context, Occurrence occurrence) {
    final colorScheme = Theme.of(context).colorScheme;
    final String directionLabel = occurrence.busDirection == 'return'
        ? 'Volta'
        : occurrence.busDirection == 'outbound'
            ? 'Ida'
            : '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withOpacity(0.55),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Data/horário: ${occurrence.date} às ${occurrence.time}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: occurrence.hasBo
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    "B.O.? ${occurrence.hasBo ? 'SIM' : 'NÃO'}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 15, color: colorScheme.outlineVariant),
            if (occurrence.busLine != null && occurrence.busLine!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🚌 Linha/ônibus: ',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        directionLabel.isNotEmpty
                            ? '${occurrence.busLine!} ($directionLabel)'
                            : occurrence.busLine!,
                        style: TextStyle(color: colorScheme.onSurface),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '📝 Descrição: ',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                Expanded(
                  child: Text(
                    occurrence.description,
                    style: TextStyle(color: colorScheme.onSurface),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  _RenderedMapData _buildMapEntities(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    bool isDark,
  ) {
    final Set<Marker> markers = {};
    final Set<Polygon> polygons = {};
    final Set<Polyline> polylines = {};
    final Set<Circle> circles = {};

    if (_myLocationMarker != null) {
      markers.add(_myLocationMarker!);
    }

    final normalizedBusFilter = _busLineQuery.trim().toLowerCase();

    for (final doc in docs) {
      final data = doc.data();
      final itemId = doc.id;
      final title = (data['title'] ?? 'Ocorrência').toString();
      final geometryType = AddressSearchService.resolveGeometryType(data);

      // Aplica filtro flutuante
      if (_filterMode == _MapFilterMode.places && geometryType == 'bus_route') {
        continue;
      }
      if (_filterMode == _MapFilterMode.bus && geometryType != 'bus_route') {
        continue;
      }

      try {
        if (geometryType == 'polygon') {
          final List<LatLng> points =
              AddressSearchService.parseLatLngList(data['polygonPoints'])
                      .isNotEmpty
                  ? AddressSearchService.parseLatLngList(data['polygonPoints'])
                  : AddressSearchService.parseLatLngList(data['coordinates']);

          if (points.length >= 3) {
            polygons.add(
              Polygon(
                polygonId: PolygonId('poly_$itemId'),
                points: points,
                strokeWidth: 3,
                strokeColor:
                    isDark ? const Color(0xFFFF6B6B) : const Color(0xFFC62828),
                fillColor: (isDark
                        ? const Color(0xFFFF5252)
                        : const Color(0xFFD32F2F))
                    .withOpacity(isDark ? 0.30 : 0.28),
                consumeTapEvents: _drawMode == _DrawMode.none,
                onTap: () {
                  if (_drawMode == _DrawMode.none) _showDetailsModal(itemId);
                },
              ),
            );
          }
        } else if (geometryType == 'bus_route') {
          final rawDetails = data['occurrenceDetails'];
          final details = rawDetails is Map
              ? Map<String, dynamic>.from(rawDetails)
              : <String, dynamic>{};
          final busLine =
              (data['busLine'] ?? details['busLine'] ?? '').toString();
          if (normalizedBusFilter.isNotEmpty &&
              !busLine.toLowerCase().contains(normalizedBusFilter)) {
            continue;
          }

          final direction = (data['busDirection'] ?? 'outbound').toString();
          final isReturn = direction == 'return';
          final routeColor = isReturn
              ? (isDark ? const Color(0xFFFFB74D) : const Color(0xFFE65100))
              : (isDark ? const Color(0xFF4FC3F7) : const Color(0xFF1565C0));

          final routePoints =
              AddressSearchService.parseLatLngList(data['routePoints']);
          if (routePoints.length >= 2) {
            polylines.add(
              Polyline(
                polylineId: PolylineId('bus_route_$itemId'),
                points: routePoints,
                color: routeColor,
                width: 5,
                patterns: isReturn
                    ? [PatternItem.dash(18), PatternItem.gap(10)]
                    : const [],
                consumeTapEvents: _drawMode == _DrawMode.none,
                onTap: () {
                  if (_drawMode == _DrawMode.none) _showDetailsModal(itemId);
                },
              ),
            );
          }

          final incidentPoint =
              AddressSearchService.parseLatLng(data['incidentPoint']) ??
                  AddressSearchService.parseLatLng(data['coordinates']) ??
                  (data['lat'] != null && data['lng'] != null
                      ? LatLng(
                          (data['lat'] as num).toDouble(),
                          (data['lng'] as num).toDouble(),
                        )
                      : (routePoints.isNotEmpty ? routePoints.last : null));

          if (incidentPoint != null) {
            circles.add(
              Circle(
                circleId: CircleId('bus_incident_circle_$itemId'),
                center: incidentPoint,
                radius: 55,
                strokeWidth: 3,
                strokeColor: routeColor,
                fillColor: routeColor.withOpacity(0.28),
                consumeTapEvents: _drawMode == _DrawMode.none,
                onTap: () {
                  if (_drawMode == _DrawMode.none) _showDetailsModal(itemId);
                },
              ),
            );
            markers.add(
              Marker(
                markerId: MarkerId('bus_incident_$itemId'),
                position: incidentPoint,
                infoWindow: InfoWindow(
                  title: busLine.isNotEmpty
                      ? 'Linha $busLine (${isReturn ? 'Volta' : 'Ida'})'
                      : title,
                  snippet: 'Clique para ver detalhes da ocorrência',
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  isReturn
                      ? BitmapDescriptor.hueOrange
                      : BitmapDescriptor.hueYellow,
                ),
                onTap: () {
                  if (_drawMode == _DrawMode.none) _showDetailsModal(itemId);
                },
              ),
            );
          }
        } else {
          // point (com retrocompatibilidade para coordinates GeoPoint ou lat/lng)
          final LatLng? position =
              AddressSearchService.parseLatLng(data['coordinates']) ??
                  (data['lat'] != null && data['lng'] != null
                      ? LatLng(
                          (data['lat'] as num).toDouble(),
                          (data['lng'] as num).toDouble(),
                        )
                      : null);

          if (position != null) {
            final rawDetails = data['occurrenceDetails'];
            final occurredBus = rawDetails is Map &&
                rawDetails['occurredBus'] == true;
            markers.add(
              Marker(
                markerId: MarkerId(itemId),
                position: position,
                infoWindow: InfoWindow(
                  title: title,
                  snippet: (data['addressFull'] ?? 'Clique para ver detalhes')
                      .toString(),
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  occurredBus
                      ? BitmapDescriptor.hueYellow
                      : BitmapDescriptor.hueRed,
                ),
                onTap: () {
                  if (_drawMode == _DrawMode.none) _showDetailsModal(itemId);
                },
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('Erro ao processar documento $itemId: $e');
      }
    }

    // Sobreposição do desenho em andamento (Polígono ou Linha de Ônibus)
    if (_drawMode == _DrawMode.polygon && _draftPoints.isNotEmpty) {
      for (int i = 0; i < _draftPoints.length; i++) {
        markers.add(
          Marker(
            markerId: MarkerId('draft_vertex_$i'),
            position: _draftPoints[i],
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueOrange,
            ),
            anchor: const Offset(0.5, 0.5),
            infoWindow: InfoWindow(title: 'Vértice ${i + 1}'),
          ),
        );
      }
      if (_draftPoints.length == 2) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('draft_polygon_line'),
            points: List<LatLng>.from(_draftPoints),
            color: isDark ? const Color(0xFFFF8A80) : const Color(0xFFD32F2F),
            width: 4,
          ),
        );
      } else if (_draftPoints.length >= 3) {
        polygons.add(
          Polygon(
            polygonId: const PolygonId('draft_polygon_preview'),
            points: List<LatLng>.from(_draftPoints),
            strokeWidth: 3,
            strokeColor:
                isDark ? const Color(0xFFFF8A80) : const Color(0xFFD32F2F),
            fillColor: (isDark
                    ? const Color(0xFFFF5252)
                    : const Color(0xFFD32F2F))
                .withOpacity(0.32),
          ),
        );
      }
    } else if (_drawMode == _DrawMode.busRoute) {
      final isReturn = _draftBusDirection == 'return';
      final draftColor = isReturn
          ? (isDark ? const Color(0xFFFFB74D) : const Color(0xFFE65100))
          : (isDark ? const Color(0xFF4FC3F7) : const Color(0xFF1565C0));

      for (int i = 0; i < _draftPoints.length; i++) {
        markers.add(
          Marker(
            markerId: MarkerId('draft_route_pt_$i'),
            position: _draftPoints[i],
            icon: BitmapDescriptor.defaultMarkerWithHue(
              isReturn
                  ? BitmapDescriptor.hueOrange
                  : BitmapDescriptor.hueCyan,
            ),
          ),
        );
      }
      if (_draftPoints.length >= 2) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('draft_bus_route_line'),
            points: List<LatLng>.from(_draftPoints),
            color: draftColor,
            width: 5,
            patterns: isReturn
                ? [PatternItem.dash(18), PatternItem.gap(10)]
                : const [],
          ),
        );
      }
      if (_draftIncidentPoint != null) {
        circles.add(
          Circle(
            circleId: const CircleId('draft_bus_incident_circle'),
            center: _draftIncidentPoint!,
            radius: 60,
            strokeWidth: 3,
            strokeColor: Colors.redAccent,
            fillColor: Colors.redAccent.withOpacity(0.32),
          ),
        );
        markers.add(
          Marker(
            markerId: const MarkerId('draft_bus_incident_marker'),
            position: _draftIncidentPoint!,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
            infoWindow: const InfoWindow(title: 'Ponto do incidente'),
          ),
        );
      }
    }

    return _RenderedMapData(
      markers: markers,
      polygons: polygons,
      polylines: polylines,
      circles: circles,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = themeController.isDarkEffective(context);
    final colorScheme = Theme.of(context).colorScheme;
    final double bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Stack(
      children: <Widget>[
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore.collection('map_markers').snapshots(),
          builder: (context, snapshot) {
            final docs = snapshot.data?.docs ?? const [];
            final rendered = _buildMapEntities(docs, isDark);

            return Stack(
              children: [
                GoogleMap(
                  onMapCreated: _onMapCreated,
                  onTap: _onMapTapped,
                  style: MapStyles.styleForBrightness(isDark),
                  initialCameraPosition: _currentPosition != null
                      ? CameraPosition(target: _currentPosition!, zoom: 12.0)
                      : _initialCameraPosition,
                  mapType: MapType.normal,
                  myLocationEnabled: _currentPosition != null &&
                      _currentPosition != _fortalezaLocation,
                  compassEnabled: true,
                  markers: rendered.markers,
                  polygons: rendered.polygons,
                  polylines: rendered.polylines,
                  circles: rendered.circles,
                  padding: EdgeInsets.only(
                    top: 112,
                    bottom: (_drawMode != _DrawMode.none ? 145.0 : 84.0) +
                        bottomInset,
                  ),
                ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(child: CircularProgressIndicator()),
              ],
            );
          },
        ),

        // Barra superior: Busca gratuita de endereço + Filtro flutuante do mapa
        Positioned(
          top: 10,
          left: 12,
          right: 12,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(12),
                    color: colorScheme.surface.withOpacity(0.95),
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _handleAddressSearch(),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Buscar rua, bairro ou cidade (gratuito)...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: colorScheme.outlineVariant,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: colorScheme.outlineVariant,
                          ),
                        ),
                        suffixIcon: _isSearchingAddress
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : IconButton(
                                tooltip: 'Buscar endereço',
                                icon: Icon(
                                  Icons.search,
                                  color: colorScheme.primary,
                                ),
                                onPressed: _handleAddressSearch,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterBar(colorScheme),
                ],
              ),
            ),
          ),
        ),

        // Links discretos de Privacidade e Termos (conformidade pública sem login)
        if (_drawMode == _DrawMode.none)
          Positioned(
            left: 12,
            bottom: 14 + bottomInset,
            child: Material(
              elevation: 3,
              borderRadius: BorderRadius.circular(999),
              color: colorScheme.surface.withOpacity(0.92),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => context.pushNamed('privacy'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.privacy_tip_outlined,
                              size: 15,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Privacidade',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        '·',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => context.pushNamed('terms'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        child: Text(
                          'Termos',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Controles flutuantes de demarcação (Desenhar área / Traçar ônibus)
        if (_drawMode == _DrawMode.none)
          Positioned(
            right: 12,
            bottom: 14 + bottomInset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FloatingActionButton.small(
                  heroTag: 'draw_bus_route_fab',
                  tooltip: 'Traçar linha de ônibus',
                  backgroundColor: colorScheme.surface,
                  foregroundColor: colorScheme.primary,
                  onPressed: () => _startDrawMode(_DrawMode.busRoute),
                  child: const Icon(Icons.directions_bus_outlined),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.extended(
                  heroTag: 'draw_area_fab',
                  backgroundColor: AppColors.primary500,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.pentagon_outlined, size: 20),
                  label: const Text(
                    'Desenhar área',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => _startDrawMode(_DrawMode.polygon),
                ),
              ],
            ),
          )
        else
          Positioned(
            left: 12,
            right: 12,
            bottom: 12 + bottomInset,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: _buildDrawingToolbar(colorScheme),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFilterBar(ColorScheme colorScheme) {
    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(12),
      color: colorScheme.surface.withOpacity(0.95),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _filterChip(
                    label: 'Todos',
                    icon: Icons.layers_outlined,
                    selected: _filterMode == _MapFilterMode.all,
                    onTap: () => setState(() => _filterMode = _MapFilterMode.all),
                  ),
                  const SizedBox(width: 6),
                  _filterChip(
                    label: 'Locais / Áreas',
                    icon: Icons.place_outlined,
                    selected: _filterMode == _MapFilterMode.places,
                    onTap: () =>
                        setState(() => _filterMode = _MapFilterMode.places),
                  ),
                  const SizedBox(width: 6),
                  _filterChip(
                    label: 'Linhas de ônibus',
                    icon: Icons.directions_bus_outlined,
                    selected: _filterMode == _MapFilterMode.bus,
                    onTap: () => setState(() => _filterMode = _MapFilterMode.bus),
                  ),
                ],
              ),
            ),
            if (_filterMode == _MapFilterMode.bus) ...[
              const SizedBox(height: 6),
              TextField(
                controller: _busFilterController,
                onChanged: (v) => setState(() => _busLineQuery = v),
                style: TextStyle(fontSize: 12.5, color: colorScheme.onSurface),
                decoration: InputDecoration(
                  hintText: 'Filtrar por código ou nome da linha (ex.: 041)...',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  suffixIcon: _busLineQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _busFilterController.clear();
                            setState(() => _busLineQuery = '');
                          },
                        )
                      : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? Colors.white : colorScheme.onSurfaceVariant,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : colorScheme.onSurface,
        ),
      ),
      selected: selected,
      selectedColor: AppColors.primary500,
      backgroundColor: colorScheme.surfaceContainerHighest.withOpacity(0.5),
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => onTap(),
    );
  }

  Widget _buildDrawingToolbar(ColorScheme colorScheme) {
    final bool isPolygon = _drawMode == _DrawMode.polygon;
    final bool canConfirm =
        isPolygon ? _draftPoints.length >= 3 : _draftPoints.length >= 2;

    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(14),
      color: colorScheme.surface,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  isPolygon ? Icons.pentagon_outlined : Icons.directions_bus,
                  color: colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isPolygon
                        ? 'Toque no mapa para marcar vértices (${_draftPoints.length} marcados · mín. 3)'
                        : (_pickingBusIncidentPoint
                            ? 'Toque no mapa para destacar o ponto exato do incidente'
                            : 'Toque no mapa para traçar a rota (${_draftPoints.length} pontos · mín. 2)'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Fechar modo de desenho',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: _cancelDrawMode,
                ),
              ],
            ),
            if (!isPolygon) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Ida', style: TextStyle(fontSize: 12)),
                    selected: _draftBusDirection == 'outbound',
                    onSelected: (_) =>
                        setState(() => _draftBusDirection = 'outbound'),
                  ),
                  ChoiceChip(
                    label: const Text('Volta', style: TextStyle(fontSize: 12)),
                    selected: _draftBusDirection == 'return',
                    onSelected: (_) =>
                        setState(() => _draftBusDirection = 'return'),
                  ),
                  FilterChip(
                    avatar: const Icon(Icons.location_on, size: 16),
                    label: Text(
                      _draftIncidentPoint != null
                          ? 'Incidente marcado'
                          : 'Marcar incidente',
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: _pickingBusIncidentPoint,
                    onSelected: (v) =>
                        setState(() => _pickingBusIncidentPoint = v),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 8,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _draftPoints.isEmpty
                          ? null
                          : () => setState(() => _draftPoints.removeLast()),
                      icon: const Icon(Icons.undo, size: 16),
                      label: const Text('Desfazer'),
                    ),
                    OutlinedButton.icon(
                      onPressed:
                          (_draftPoints.isEmpty && _draftIncidentPoint == null)
                              ? null
                              : () => setState(() {
                                    _draftPoints.clear();
                                    _draftIncidentPoint = null;
                                  }),
                      icon: const Icon(Icons.delete_sweep_outlined, size: 16),
                      label: const Text('Limpar'),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: canConfirm ? _confirmDrawnGeometry : null,
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(isPolygon ? 'Confirmar área' : 'Confirmar trajeto'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RenderedMapData {
  final Set<Marker> markers;
  final Set<Polygon> polygons;
  final Set<Polyline> polylines;
  final Set<Circle> circles;

  const _RenderedMapData({
    required this.markers,
    required this.polygons,
    required this.polylines,
    required this.circles,
  });
}

class Occurrence {
  final String date;
  final String time;
  final bool hasBo;
  final String street;
  final String number;
  final String neighborhood;
  final String city;
  final String state;
  final String cep;
  final String description;
  final String? busLine;
  final String? busDirection;

  Occurrence({
    required this.date,
    required this.time,
    required this.hasBo,
    required this.street,
    required this.number,
    required this.neighborhood,
    required this.city,
    required this.state,
    required this.cep,
    required this.description,
    this.busLine,
    this.busDirection,
  });
}

class MapItemData {
  final String id;
  final String title;
  final String addressFull;
  final String geometryType;
  final List<Occurrence> occurrences;

  MapItemData({
    required this.id,
    required this.title,
    required this.addressFull,
    required this.geometryType,
    required this.occurrences,
  });
}
