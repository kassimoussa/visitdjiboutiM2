import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import '../../core/config/map_config.dart';

/// Mini-carte d'un lieu (pages de détail POI / événement), MapLibre + OpenFreeMap.
class MapLocationPreview extends StatefulWidget {
  final LatLng position;
  final Color pinColor;

  const MapLocationPreview({
    super.key,
    required this.position,
    this.pinColor = const Color(0xFF3860F8),
  });

  @override
  State<MapLocationPreview> createState() => _MapLocationPreviewState();
}

class _MapLocationPreviewState extends State<MapLocationPreview> {
  MapLibreMapController? _controller;

  String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  Future<void> _onStyleLoaded() async {
    final controller = _controller;
    if (controller == null) return;
    await controller.addCircle(
      CircleOptions(
        geometry: widget.position,
        circleRadius: 9,
        circleColor: _hex(widget.pinColor),
        circleStrokeColor: '#FFFFFF',
        circleStrokeWidth: 3,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MapLibreMap(
      styleString: MapConfig.styleUrl,
      initialCameraPosition: CameraPosition(
        target: widget.position,
        zoom: MapConfig.detailZoom,
      ),
      minMaxZoomPreference: const MinMaxZoomPreference(
        MapConfig.minZoom,
        MapConfig.maxZoom,
      ),
      onMapCreated: (controller) => _controller = controller,
      onStyleLoadedCallback: _onStyleLoaded,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      compassEnabled: false,
      attributionButtonPosition: AttributionButtonPosition.bottomLeft,
    );
  }
}
