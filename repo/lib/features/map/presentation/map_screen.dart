import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.focusLatitude, this.focusLongitude});

  final double? focusLatitude;
  final double? focusLongitude;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  Position? _myPosition;
  bool _initialized = false;
  bool _mapError = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm != LocationPermission.denied &&
          perm != LocationPermission.deniedForever) {
        _myPosition = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        ).timeout(const Duration(seconds: 10), onTimeout: () {
          throw Exception('Konum zaman aşımı');
        });
      }
    } catch (_) {
      // konum alınamazsa default merkez kullan
    }
    if (mounted) setState(() => _initialized = true);
  }

  Future<void> _refreshLocation() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      setState(() => _myPosition = p);
      if (!_mapError) {
        _mapController.move(LatLng(p.latitude, p.longitude), 15);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Konum alınamadı: $e')),
        );
      }
    }
  }

  LatLng get _center {
    if (widget.focusLatitude != null && widget.focusLongitude != null) {
      return LatLng(widget.focusLatitude!, widget.focusLongitude!);
    }
    if (_myPosition != null) {
      return LatLng(_myPosition!.latitude, _myPosition!.longitude);
    }
    return const LatLng(38.4017, 42.1083); // Bitlis (default)
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Konum'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _refreshLocation,
            tooltip: 'Konumumu bul',
          ),
        ],
      ),
      body: !_initialized
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // --- Koordinat bilgi şeridi (her zaman görünür) ---
                _CoordBanner(
                  myPosition: _myPosition,
                  focusLat: widget.focusLatitude,
                  focusLon: widget.focusLongitude,
                ),
                // --- Harita veya fallback ---
                Expanded(
                  child: _mapError
                      ? _OfflineFallback(
                          position: _myPosition,
                          focusLat: widget.focusLatitude,
                          focusLon: widget.focusLongitude,
                        )
                      : _buildMap(scheme),
                ),
              ],
            ),
    );
  }

  Widget _buildMap(ColorScheme scheme) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _center,
        initialZoom: 14,
        minZoom: 3,
        maxZoom: 18,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'tr.edu.beu.afetnet',
          tileProvider: NetworkTileProvider(),
          errorTileCallback: (tile, error, stackTrace) {
            if (mounted && !_mapError) {
              setState(() => _mapError = true);
            }
          },
        ),
        if (_myPosition != null)
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(_myPosition!.latitude, _myPosition!.longitude),
                width: 32,
                height: 32,
                child: Container(
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
            ],
          ),
        if (widget.focusLatitude != null && widget.focusLongitude != null)
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(widget.focusLatitude!, widget.focusLongitude!),
                width: 48,
                height: 48,
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: scheme.error,
                  size: 48,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _CoordBanner extends StatelessWidget {
  const _CoordBanner({
    required this.myPosition,
    required this.focusLat,
    required this.focusLon,
  });
  final Position? myPosition;
  final double? focusLat;
  final double? focusLon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: scheme.secondaryContainer.withOpacity(0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (myPosition != null) ...[
            Row(children: [
              Icon(Icons.my_location, size: 16, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                'Benim konumum:  '
                '${myPosition!.latitude.toStringAsFixed(6)}, '
                '${myPosition!.longitude.toStringAsFixed(6)}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(fontFamily: 'monospace'),
              ),
            ]),
          ] else ...[
            Row(children: [
              Icon(Icons.location_off, size: 16, color: scheme.error),
              const SizedBox(width: 6),
              const Text('Konum alınamadı',
                  style: TextStyle(fontSize: 12)),
            ]),
          ],
          if (focusLat != null && focusLon != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              Icon(Icons.warning_amber_rounded, size: 16, color: scheme.error),
              const SizedBox(width: 6),
              Text(
                'SOS konumu:  '
                '${focusLat!.toStringAsFixed(6)}, '
                '${focusLon!.toStringAsFixed(6)}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(
                        fontFamily: 'monospace', color: scheme.error),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}

class _OfflineFallback extends StatelessWidget {
  const _OfflineFallback({
    required this.position,
    required this.focusLat,
    required this.focusLon,
  });
  final Position? position;
  final double? focusLat;
  final double? focusLon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.surfaceContainerLow,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi_off, size: 64, color: scheme.outline),
              const SizedBox(height: 16),
              Text(
                'İnternet yok — harita tile\'ları yüklenemiyor',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: scheme.outline),
              ),
              const SizedBox(height: 24),
              if (position != null)
                _CoordCard(
                  icon: Icons.my_location,
                  label: 'Benim konumum',
                  lat: position!.latitude,
                  lon: position!.longitude,
                  color: scheme.primaryContainer,
                ),
              if (focusLat != null && focusLon != null) ...[
                const SizedBox(height: 12),
                _CoordCard(
                  icon: Icons.warning_amber_rounded,
                  label: 'SOS konumu',
                  lat: focusLat!,
                  lon: focusLon!,
                  color: scheme.errorContainer,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CoordCard extends StatelessWidget {
  const _CoordCard({
    required this.icon,
    required this.label,
    required this.lat,
    required this.lon,
    required this.color,
  });
  final IconData icon;
  final String label;
  final double lat;
  final double lon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  'Enlem: ${lat.toStringAsFixed(6)}\n'
                  'Boylam: ${lon.toStringAsFixed(6)}',
                  style: const TextStyle(
                      fontFamily: 'monospace', fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
