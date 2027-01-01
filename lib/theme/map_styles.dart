/// Estilos do Google Maps e templates de tiles sincronizados com o tema claro/escuro.
class MapStyles {
  /// Estilo claro padrão do Google Maps (null limpa qualquer estilo customizado).
  static const String? lightMapStyleJson = null;

  /// Templates de tiles caso uma camada Flutter Map / tile seja adicionada futuramente.
  static const String lightTileUrlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String darkTileUrlTemplate =
      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';

  /// Estilo escuro otimizado para contraste de marcadores de alerta (vermelho/amarelo/azul).
  static const String darkMapStyleJson = '''
[
  {
    "elementType": "geometry",
    "stylers": [{"color": "#1d2433"}]
  },
  {
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#9aa8c2"}]
  },
  {
    "elementType": "labels.text.stroke",
    "stylers": [{"color": "#161c28"}]
  },
  {
    "featureType": "administrative.locality",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#d5dff2"}]
  },
  {
    "featureType": "poi",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#7f92b3"}]
  },
  {
    "featureType": "poi.park",
    "elementType": "geometry",
    "stylers": [{"color": "#1f322f"}]
  },
  {
    "featureType": "poi.park",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#6b9a76"}]
  },
  {
    "featureType": "road",
    "elementType": "geometry",
    "stylers": [{"color": "#2f3b52"}]
  },
  {
    "featureType": "road",
    "elementType": "geometry.stroke",
    "stylers": [{"color": "#1e2636"}]
  },
  {
    "featureType": "road",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#b7c4db"}]
  },
  {
    "featureType": "road.highway",
    "elementType": "geometry",
    "stylers": [{"color": "#3d4e6e"}]
  },
  {
    "featureType": "road.highway",
    "elementType": "geometry.stroke",
    "stylers": [{"color": "#253147"}]
  },
  {
    "featureType": "road.highway",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#e2e8f5"}]
  },
  {
    "featureType": "transit",
    "elementType": "geometry",
    "stylers": [{"color": "#28354d"}]
  },
  {
    "featureType": "transit.station",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#a8b8d6"}]
  },
  {
    "featureType": "water",
    "elementType": "geometry",
    "stylers": [{"color": "#121c2e"}]
  },
  {
    "featureType": "water",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#647ba3"}]
  }
]
''';

  static String? styleForBrightness(bool isDark) {
    return isDark ? darkMapStyleJson : lightMapStyleJson;
  }

  static String tileTemplateForBrightness(bool isDark) {
    return isDark ? darkTileUrlTemplate : lightTileUrlTemplate;
  }
}
