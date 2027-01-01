import 'dart:convert';
import 'package:alertzone/service/address_search_service.dart';
import 'package:alertzone/service/auth_service.dart';
import 'package:alertzone/theme/app_colors.dart';
import 'package:alertzone/theme/map_styles.dart';
import 'package:alertzone/theme/theme_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class RegisterOccurrenceScreen extends StatefulWidget {
  final LatLng? initialCoordinates;
  final String? initialGeometryType; // 'point' | 'polygon' | 'bus_route'
  final List<LatLng>? initialPolygonPoints;
  final List<LatLng>? initialRoutePoints;
  final LatLng? initialIncidentPoint;
  final String? initialBusDirection;
  final String? docIdToEdit;
  final Map<String, dynamic>? initialData;

  const RegisterOccurrenceScreen({
    super.key,
    this.initialCoordinates,
    this.initialGeometryType,
    this.initialPolygonPoints,
    this.initialRoutePoints,
    this.initialIncidentPoint,
    this.initialBusDirection,
    this.docIdToEdit,
    this.initialData,
  });

  @override
  State<RegisterOccurrenceScreen> createState() =>
      _RegisterOccurrenceScreenState();
}

class _RegisterOccurrenceScreenState extends State<RegisterOccurrenceScreen> {
  static const LatLng _fortalezaLocation = LatLng(-3.732778, -38.526944);

  final _formKey = GlobalKey<FormState>();
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _authService = AuthService();

  GoogleMapController? _miniMapController;

  String _geometryType = 'point'; // 'point' | 'polygon' | 'bus_route'
  String _busDirection = 'outbound'; // 'outbound' | 'return'
  bool _pickingIncidentOnMap = false;

  LatLng? _selectedPoint;
  List<LatLng> _polygonPoints = [];
  List<LatLng> _routePoints = [];
  LatLng? _incidentPoint;

  final TextEditingController _mapSearchController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _cepController = TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _busLineController = TextEditingController();
  final TextEditingController _numberController = TextEditingController();
  final TextEditingController _neighborhoodController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();

  bool _houveBO = false;
  bool _ocorreuOnibus = false;
  bool _isLoading = false;
  bool _isSearchingAddress = false;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isDataLoaded = false;

  @override
  void initState() {
    super.initState();
    _applyInitialExtra();
  }

  void _applyInitialExtra() {
    if (widget.initialGeometryType != null) {
      _geometryType = widget.initialGeometryType!;
      if (_geometryType == 'bus_route') {
        _ocorreuOnibus = true;
      }
    }
    if (widget.initialPolygonPoints != null &&
        widget.initialPolygonPoints!.isNotEmpty) {
      _polygonPoints = List<LatLng>.from(widget.initialPolygonPoints!);
      _geometryType = 'polygon';
    }
    if (widget.initialRoutePoints != null &&
        widget.initialRoutePoints!.isNotEmpty) {
      _routePoints = List<LatLng>.from(widget.initialRoutePoints!);
      _geometryType = 'bus_route';
      _ocorreuOnibus = true;
    }
    if (widget.initialIncidentPoint != null) {
      _incidentPoint = widget.initialIncidentPoint;
    }
    if (widget.initialBusDirection != null &&
        widget.initialBusDirection!.isNotEmpty) {
      _busDirection = widget.initialBusDirection!;
    }
    if (widget.initialCoordinates != null && _geometryType == 'point') {
      _selectedPoint = widget.initialCoordinates;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.docIdToEdit != null &&
        widget.initialData != null &&
        !_isDataLoaded) {
      _loadInitialData(widget.initialData!);
      _isDataLoaded = true;
    }
  }

  void _loadInitialData(Map<String, dynamic> data) {
    final rawDetails = data['occurrenceDetails'];
    final details = rawDetails is Map
        ? Map<String, dynamic>.from(rawDetails)
        : <String, dynamic>{};

    _geometryType = AddressSearchService.resolveGeometryType(data);
    _busDirection = (data['busDirection'] ?? 'outbound').toString();

    _descriptionController.text =
        (details['description'] ?? data['description'] ?? '').toString();
    _busLineController.text =
        (data['busLine'] ?? details['busLine'] ?? '').toString();
    _houveBO = details['hasBo'] == true;
    _ocorreuOnibus =
        details['occurredBus'] == true || _geometryType == 'bus_route';

    _cepController.text = (data['cep'] ?? '').toString();
    _streetController.text = (data['street'] ?? '').toString();
    _numberController.text = (data['number'] ?? '').toString();
    _neighborhoodController.text = (data['neighborhood'] ?? '').toString();
    _cityController.text = (data['city'] ?? '').toString();
    _stateController.text = (data['state'] ?? '').toString();
    _countryController.text = (data['country'] ?? 'Brasil').toString();

    if (_geometryType == 'polygon') {
      final pts = AddressSearchService.parseLatLngList(data['polygonPoints']);
      _polygonPoints = pts.isNotEmpty
          ? pts
          : AddressSearchService.parseLatLngList(data['coordinates']);
    } else if (_geometryType == 'bus_route') {
      _routePoints = AddressSearchService.parseLatLngList(data['routePoints']);
      _incidentPoint = AddressSearchService.parseLatLng(data['incidentPoint']) ??
          AddressSearchService.parseLatLng(data['coordinates']);
    } else {
      _selectedPoint = AddressSearchService.parseLatLng(data['coordinates']) ??
          (data['lat'] != null && data['lng'] != null
              ? LatLng(
                  (data['lat'] as num).toDouble(),
                  (data['lng'] as num).toDouble(),
                )
              : null);
    }

    if (details['fullDateTime'] is Timestamp) {
      final fullDateTime = (details['fullDateTime'] as Timestamp).toDate();
      _selectedDate =
          DateTime(fullDateTime.year, fullDateTime.month, fullDateTime.day);
      _selectedTime = TimeOfDay.fromDateTime(fullDateTime);
      _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
      _timeController.text = _selectedTime!.format(context);
    }

    if (_cepController.text.isNotEmpty) {
      _cepValidated = true;
    }

    setState(() {});
  }

  @override
  void dispose() {
    _mapSearchController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _cepController.dispose();
    _streetController.dispose();
    _busLineController.dispose();
    _numberController.dispose();
    _neighborhoodController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  LatLng _initialMapCenter() {
    if (_geometryType == 'polygon' && _polygonPoints.isNotEmpty) {
      return AddressSearchService.computeCentroid(_polygonPoints);
    }
    if (_geometryType == 'bus_route') {
      if (_incidentPoint != null) return _incidentPoint!;
      if (_routePoints.isNotEmpty) {
        return AddressSearchService.computeCentroid(_routePoints);
      }
    }
    if (_selectedPoint != null) return _selectedPoint!;
    if (widget.initialCoordinates != null) return widget.initialCoordinates!;
    return _fortalezaLocation;
  }

  Future<void> _searchAddressOnMiniMap() async {
    final query = _mapSearchController.text.trim();
    if (query.isEmpty || _isSearchingAddress) return;
    FocusScope.of(context).unfocus();

    setState(() => _isSearchingAddress = true);
    final result = await AddressSearchService.searchAddress(query);
    if (!mounted) return;
    setState(() => _isSearchingAddress = false);

    if (result != null) {
      _miniMapController?.animateCamera(
        CameraUpdate.newLatLngZoom(result.position, 16.0),
      );
      if (_geometryType == 'point' && _selectedPoint == null) {
        setState(() => _selectedPoint = result.position);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Endereço não encontrado. Tente incluir bairro ou cidade.'),
        ),
      );
    }
  }

  void _onMiniMapTap(LatLng pos) {
    setState(() {
      if (_geometryType == 'point') {
        _selectedPoint = pos;
      } else if (_geometryType == 'polygon') {
        _polygonPoints.add(pos);
      } else if (_geometryType == 'bus_route') {
        if (_pickingIncidentOnMap) {
          _incidentPoint = pos;
          _pickingIncidentOnMap = false;
        } else {
          _routePoints.add(pos);
        }
      }
    });
  }

  Future<void> _searchCep() async {
    final cep = _cepController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cep.length != 8) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final url = Uri.parse('https://viacep.com.br/ws/$cep/json/');
      final response = await http.get(url);
      final data = jsonDecode(response.body);

      if (!mounted) return;
      if (response.statusCode == 200 &&
          data is Map &&
          data.containsKey('cep') &&
          data['erro'] != true) {
        _streetController.text = (data['logradouro'] ?? '').toString();
        _neighborhoodController.text = (data['bairro'] ?? '').toString();
        _cityController.text = (data['localidade'] ?? '').toString();
        _stateController.text = (data['uf'] ?? '').toString();
        _countryController.text = 'Brasil';

        final searchStr = [
          _streetController.text,
          _neighborhoodController.text,
          _cityController.text,
          _stateController.text,
        ].where((s) => s.trim().isNotEmpty).join(', ');
        if (searchStr.isNotEmpty) {
          final geo = await AddressSearchService.searchAddress(searchStr);
          if (geo != null && mounted) {
            _miniMapController?.animateCamera(
              CameraUpdate.newLatLngZoom(geo.position, 16.0),
            );
            if (_geometryType == 'point' && _selectedPoint == null) {
              setState(() => _selectedPoint = geo.position);
            }
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CEP não encontrado ou inválido.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro de conexão ao buscar CEP.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (pickedDate != null && mounted) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: _selectedTime ?? TimeOfDay.now(),
      );

      if (pickedTime != null && mounted) {
        setState(() {
          _selectedDate = pickedDate;
          _selectedTime = pickedTime;
          _dateController.text = DateFormat('dd/MM/yyyy').format(pickedDate);
          _timeController.text = pickedTime.format(context);
        });
      }
    }
  }

  Future<void> _registerOccurrence() async {
    if (!(_formKey.currentState?.validate() ?? false) || _isLoading) return;

    if (_geometryType == 'polygon' && _polygonPoints.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Marque pelo menos 3 vértices no mapa para a área de risco.'),
        ),
      );
      return;
    }

    if (_geometryType == 'bus_route') {
      if (_busLineController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informe o código ou nome da linha de ônibus.')),
        );
        return;
      }
      if (_routePoints.length < 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trace pelo menos 2 pontos da rota da linha de ônibus no mapa.'),
          ),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      // Permite usuários anônimos registrarem ocorrências automaticamente
      User? user = _auth.currentUser;
      user ??= await _authService.signInAnonymously();
      if (user == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível iniciar sessão para salvar.'),
            ),
          );
        }
        return;
      }

      LatLng? centerCoords;
      if (_geometryType == 'polygon') {
        centerCoords = AddressSearchService.computeCentroid(_polygonPoints);
      } else if (_geometryType == 'bus_route') {
        centerCoords = _incidentPoint ?? _routePoints.last;
      } else {
        centerCoords = _selectedPoint;
        if (centerCoords == null) {
          final addrText = [
            _streetController.text,
            _numberController.text,
            _neighborhoodController.text,
            _cityController.text,
            _stateController.text,
          ].where((e) => e.trim().isNotEmpty).join(', ');
          if (addrText.isNotEmpty) {
            final res = await AddressSearchService.searchAddress(addrText);
            centerCoords = res?.position;
          }
        }
      }

      if (centerCoords == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Toque no mapa ou informe um endereço/CEP válido para localizar a ocorrência.',
              ),
            ),
          );
        }
        return;
      }

      final now = DateTime.now();
      final fullDateTime = (_selectedDate != null && _selectedTime != null)
          ? DateTime(
              _selectedDate!.year,
              _selectedDate!.month,
              _selectedDate!.day,
              _selectedTime!.hour,
              _selectedTime!.minute,
            )
          : now;

      final addressParts = [
        _streetController.text.trim(),
        if (_numberController.text.trim().isNotEmpty)
          'Nº ${_numberController.text.trim()}',
        _neighborhoodController.text.trim(),
        _cityController.text.trim(),
        _stateController.text.trim(),
      ].where((p) => p.isNotEmpty).toList();

      final String fullAddress = addressParts.isNotEmpty
          ? addressParts.join(', ')
          : (_geometryType == 'bus_route'
              ? 'Linha ${_busLineController.text.trim()} (${_busDirection == 'return' ? 'Volta' : 'Ida'})'
              : 'Coordenadas: ${centerCoords.latitude.toStringAsFixed(5)}, ${centerCoords.longitude.toStringAsFixed(5)}');

      final bool isEditing = widget.docIdToEdit != null;
      final String legacyType = _geometryType == 'polygon' ? 'area' : 'point';

      final Map<String, dynamic> dataToSave = {
        'geometryType': _geometryType,
        'type': legacyType,
        'lat': centerCoords.latitude,
        'lng': centerCoords.longitude,
        'coordinates': _geometryType == 'polygon'
            ? _polygonPoints
                .map((p) => GeoPoint(p.latitude, p.longitude))
                .toList()
            : GeoPoint(centerCoords.latitude, centerCoords.longitude),
        'cep': _cepController.text.trim(),
        'street': _streetController.text.trim(),
        'number': _numberController.text.trim(),
        'neighborhood': _neighborhoodController.text.trim(),
        'city': _cityController.text.trim(),
        'state': _stateController.text.trim(),
        'country': _countryController.text.trim().isEmpty
            ? 'Brasil'
            : _countryController.text.trim(),
        'addressFull': fullAddress,
        'occurrenceDetails': {
          'description': _descriptionController.text.trim(),
          'fullDateTime': fullDateTime,
          'hasBo': _houveBO,
          'occurredBus': _ocorreuOnibus || _geometryType == 'bus_route',
          'busLine': (_ocorreuOnibus || _geometryType == 'bus_route')
              ? _busLineController.text.trim()
              : null,
        },
      };

      if (_geometryType == 'polygon') {
        dataToSave['polygonPoints'] =
            AddressSearchService.toFirestorePoints(_polygonPoints);
      } else if (_geometryType == 'bus_route') {
        final inc = _incidentPoint ?? _routePoints.last;
        dataToSave['busLine'] = _busLineController.text.trim();
        dataToSave['busDirection'] = _busDirection;
        dataToSave['routePoints'] =
            AddressSearchService.toFirestorePoints(_routePoints);
        dataToSave['incidentPoint'] = AddressSearchService.toFirestorePoint(inc);
      }

      if (isEditing) {
        await _firestore
            .collection('map_markers')
            .doc(widget.docIdToEdit)
            .set(dataToSave, SetOptions(merge: true));
      } else {
        final occurrenceId = _firestore.collection('map_markers').doc().id;
        final authorLabel = user.isAnonymous
            ? 'Anônimo'
            : (user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : 'Usuário');

        final String defaultTitle = _geometryType == 'polygon'
            ? (_neighborhoodController.text.trim().isNotEmpty
                ? 'Área de Risco: ${_neighborhoodController.text.trim()}'
                : 'Área de Risco demarcada')
            : _geometryType == 'bus_route'
                ? 'Ônibus ${_busLineController.text.trim()} (${_busDirection == 'return' ? 'Volta' : 'Ida'})'
                : 'Ocorrência registrada por $authorLabel';

        dataToSave.addAll({
          'markerId': occurrenceId,
          'title': defaultTitle,
          'userId': user.uid,
          'isAnonymousAuthor': user.isAnonymous,
          'createdAt': FieldValue.serverTimestamp(),
        });

        await _firestore
            .collection('map_markers')
            .doc(occurrenceId)
            .set(dataToSave);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Ocorrência atualizada com sucesso!'
                : 'Ocorrência registrada com sucesso!',
          ),
        ),
      );

      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar ocorrência: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildInteractiveMiniMap(bool isDark, ColorScheme colorScheme) {
    final Set<Marker> markers = {};
    final Set<Polygon> polygons = {};
    final Set<Polyline> polylines = {};
    final Set<Circle> circles = {};

    if (_geometryType == 'point' && _selectedPoint != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('selected_point'),
          position: _selectedPoint!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      );
    } else if (_geometryType == 'polygon') {
      for (int i = 0; i < _polygonPoints.length; i++) {
        markers.add(
          Marker(
            markerId: MarkerId('v_$i'),
            position: _polygonPoints[i],
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueOrange,
            ),
          ),
        );
      }
      if (_polygonPoints.length == 2) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('poly_edge'),
            points: _polygonPoints,
            color: Colors.redAccent,
            width: 4,
          ),
        );
      } else if (_polygonPoints.length >= 3) {
        polygons.add(
          Polygon(
            polygonId: const PolygonId('poly_area'),
            points: _polygonPoints,
            strokeWidth: 3,
            strokeColor: Colors.redAccent,
            fillColor: Colors.redAccent.withOpacity(0.28),
          ),
        );
      }
    } else if (_geometryType == 'bus_route') {
      final isReturn = _busDirection == 'return';
      final color = isReturn ? Colors.deepOrange : Colors.blue;
      for (int i = 0; i < _routePoints.length; i++) {
        markers.add(
          Marker(
            markerId: MarkerId('r_$i'),
            position: _routePoints[i],
            icon: BitmapDescriptor.defaultMarkerWithHue(
              isReturn ? BitmapDescriptor.hueOrange : BitmapDescriptor.hueCyan,
            ),
          ),
        );
      }
      if (_routePoints.length >= 2) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('bus_poly'),
            points: _routePoints,
            color: color,
            width: 5,
            patterns: isReturn
                ? [PatternItem.dash(18), PatternItem.gap(10)]
                : const [],
          ),
        );
      }
      if (_incidentPoint != null) {
        circles.add(
          Circle(
            circleId: const CircleId('inc_circle'),
            center: _incidentPoint!,
            radius: 55,
            strokeWidth: 3,
            strokeColor: Colors.redAccent,
            fillColor: Colors.redAccent.withOpacity(0.28),
          ),
        );
        markers.add(
          Marker(
            markerId: const MarkerId('inc_marker'),
            position: _incidentPoint!,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _mapSearchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _searchAddressOnMiniMap(),
          decoration: InputDecoration(
            hintText: 'Buscar endereço no mapa (sem Google Places)...',
            border: const OutlineInputBorder(),
            isDense: true,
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
                    icon: const Icon(Icons.search),
                    onPressed: _searchAddressOnMiniMap,
                  ),
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 240,
            child: GoogleMap(
              onMapCreated: (c) => _miniMapController = c,
              onTap: _onMiniMapTap,
              style: MapStyles.styleForBrightness(isDark),
              initialCameraPosition: CameraPosition(
                target: _initialMapCenter(),
                zoom: 14.0,
              ),
              markers: markers,
              polygons: polygons,
              polylines: polylines,
              circles: circles,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _geometryType == 'polygon'
                  ? 'Vértices marcados: ${_polygonPoints.length} (mín. 3)'
                  : _geometryType == 'bus_route'
                      ? (_pickingIncidentOnMap
                          ? 'Toque no mapa para marcar o ponto do incidente'
                          : 'Pontos na rota: ${_routePoints.length} (mín. 2)')
                      : (_selectedPoint != null
                          ? 'Ponto selecionado no mapa'
                          : 'Toque no mapa para marcar o ponto'),
              style: TextStyle(
                fontSize: 12.5,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                if (_geometryType == 'bus_route')
                  FilterChip(
                    avatar: const Icon(Icons.location_on, size: 16),
                    label: Text(
                      _incidentPoint != null
                          ? 'Incidente marcado'
                          : 'Marcar incidente',
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: _pickingIncidentOnMap,
                    onSelected: (v) => setState(() => _pickingIncidentOnMap = v),
                  ),
                if (_geometryType == 'polygon' && _polygonPoints.isNotEmpty)
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _polygonPoints.removeLast()),
                    icon: const Icon(Icons.undo, size: 16),
                    label: const Text('Desfazer'),
                  ),
                if (_geometryType == 'bus_route' && _routePoints.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(() => _routePoints.removeLast()),
                    icon: const Icon(Icons.undo, size: 16),
                    label: const Text('Desfazer'),
                  ),
                if ((_geometryType == 'polygon' && _polygonPoints.isNotEmpty) ||
                    (_geometryType == 'bus_route' &&
                        (_routePoints.isNotEmpty || _incidentPoint != null)))
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _polygonPoints.clear();
                      _routePoints.clear();
                      _incidentPoint = null;
                    }),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Limpar'),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.docIdToEdit != null;
    final bool isDark = themeController.isDarkEffective(context);
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Tipo de Ocorrência / Geometria',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'point',
                    label: Text('Ponto'),
                    icon: Icon(Icons.place_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: 'polygon',
                    label: Text('Área'),
                    icon: Icon(Icons.pentagon_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: 'bus_route',
                    label: Text('Ônibus'),
                    icon: Icon(Icons.directions_bus_outlined, size: 18),
                  ),
                ],
                selected: {_geometryType},
                onSelectionChanged: isEditing
                    ? null
                    : (sel) {
                        if (sel.isNotEmpty) {
                          setState(() {
                            _geometryType = sel.first;
                            _pickingIncidentOnMap = false;
                            if (_geometryType == 'bus_route') {
                              _ocorreuOnibus = true;
                            }
                          });
                        }
                      },
              ),
            ),
            const SizedBox(height: 16),
            if (_geometryType == 'bus_route') ...[
              const Text(
                'Linha do Ônibus *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _busLineController,
                validator: (v) => (_geometryType == 'bus_route' &&
                        (v == null || v.trim().isEmpty))
                    ? 'Informe o código ou nome da linha.'
                    : null,
                decoration: const InputDecoration(
                  hintText: 'Ex: 041 - Parangaba / Oliveira Paiva',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Sentido do Trajeto',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'outbound',
                    label: Text('Ida'),
                    icon: Icon(Icons.arrow_forward, size: 18),
                  ),
                  ButtonSegment(
                    value: 'return',
                    label: Text('Volta'),
                    icon: Icon(Icons.arrow_back, size: 18),
                  ),
                ],
                selected: {_busDirection},
                onSelectionChanged: (sel) {
                  if (sel.isNotEmpty) {
                    setState(() => _busDirection = sel.first);
                  }
                },
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              'Localização no Mapa',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildInteractiveMiniMap(isDark, colorScheme),
            const SizedBox(height: 20),
            const Text(
              'Descrição *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Campo obrigatório.' : null,
              decoration: const InputDecoration(
                hintText: 'Descreva o que ocorreu...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Data e Horário *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _dateController,
                    readOnly: true,
                    onTap: _selectDateTime,
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Data obrigatória.' : null,
                    decoration: InputDecoration(
                      hintText: 'DD/MM/AAAA',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.calendar_month),
                        onPressed: _selectDateTime,
                      ),
                    ),
                  ),
                ),
                if (_timeController.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: SizedBox(
                      width: 86,
                      child: TextFormField(
                        controller: _timeController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const Text(
                  'Houve Registro de B.O?',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Switch(
                  value: _houveBO,
                  onChanged: (value) => setState(() => _houveBO = value),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'CEP (opcional se já demarcou no mapa)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _cepController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: '00000-000',
                border: const OutlineInputBorder(),
                suffixIcon: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        icon: const Icon(Icons.search),
                        onPressed: _searchCep,
                      ),
              ),
              onEditingComplete: _searchCep,
            ),
            const SizedBox(height: 16),
            if (_geometryType == 'point') ...[
              TextFormField(
                controller: _streetController,
                decoration: const InputDecoration(
                  labelText: 'Rua / Logradouro (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _numberController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Número (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _neighborhoodController,
                    decoration: const InputDecoration(
                      labelText: 'Bairro (opcional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _cityController,
                    decoration: const InputDecoration(
                      labelText: 'Cidade (opcional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            if (_geometryType != 'bus_route') ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Text(
                    'Ocorreu dentro de um ônibus?',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Switch(
                    value: _ocorreuOnibus,
                    onChanged: (value) =>
                        setState(() => _ocorreuOnibus = value),
                  ),
                ],
              ),
              if (_ocorreuOnibus) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _busLineController,
                  decoration: const InputDecoration(
                    labelText: 'Linha do Ônibus',
                    hintText: 'Ex: 041 - Parangaba',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 24),
            SafeArea(
              top: false,
              bottom: true,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: 24.0 + MediaQuery.of(context).viewPadding.bottom,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _registerOccurrence,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary500,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            isEditing ? 'ATUALIZAR' : 'REGISTRAR OCORRÊNCIA',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
