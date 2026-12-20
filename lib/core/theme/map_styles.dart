/// Warm coffee-shop Google Maps JSON styles for Light & Dark themes.
abstract final class MapStyles {
  static const String warmLight = '''
[
  {
    "elementType": "geometry",
    "stylers": [{"color": "#f4ede2"}]
  },
  {
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#5c4338"}]
  },
  {
    "elementType": "labels.text.stroke",
    "stylers": [{"color": "#fbf6ef"}]
  },
  {
    "featureType": "administrative.locality",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#4a2c20"}]
  },
  {
    "featureType": "poi",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#7b5e4f"}]
  },
  {
    "featureType": "poi.park",
    "elementType": "geometry",
    "stylers": [{"color": "#d5e3d4"}]
  },
  {
    "featureType": "poi.park",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#2e5a44"}]
  },
  {
    "featureType": "road",
    "elementType": "geometry",
    "stylers": [{"color": "#fffbf5"}]
  },
  {
    "featureType": "road",
    "elementType": "geometry.stroke",
    "stylers": [{"color": "#e5d7c6"}]
  },
  {
    "featureType": "road.highway",
    "elementType": "geometry",
    "stylers": [{"color": "#ecdcc9"}]
  },
  {
    "featureType": "water",
    "elementType": "geometry",
    "stylers": [{"color": "#c9dddd"}]
  },
  {
    "featureType": "water",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#4d6b6d"}]
  }
]
''';

  static const String warmDark = '''
[
  {
    "elementType": "geometry",
    "stylers": [{"color": "#1b1512"}]
  },
  {
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#c5b3a3"}]
  },
  {
    "elementType": "labels.text.stroke",
    "stylers": [{"color": "#15100d"}]
  },
  {
    "featureType": "administrative.locality",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#e8c5a5"}]
  },
  {
    "featureType": "poi.park",
    "elementType": "geometry",
    "stylers": [{"color": "#1c2e24"}]
  },
  {
    "featureType": "poi.park",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#6fb58e"}]
  },
  {
    "featureType": "road",
    "elementType": "geometry",
    "stylers": [{"color": "#2c221c"}]
  },
  {
    "featureType": "road",
    "elementType": "geometry.stroke",
    "stylers": [{"color": "#211915"}]
  },
  {
    "featureType": "road.highway",
    "elementType": "geometry",
    "stylers": [{"color": "#3d2f27"}]
  },
  {
    "featureType": "water",
    "elementType": "geometry",
    "stylers": [{"color": "#182629"}]
  },
  {
    "featureType": "water",
    "elementType": "labels.text.fill",
    "stylers": [{"color": "#7a9a9e"}]
  }
]
''';
}
