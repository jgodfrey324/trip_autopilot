import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.items, required this.title});

  final List<Map<String, dynamic>> items;
  final String title;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _lisbon = LatLng(38.7223, -9.1393);
  GoogleMapController? _controller;

  Set<Marker> _markers() {
    final markers = <Marker>{};
    for (final item in widget.items) {
      final lat = (item['lat'] as num?)?.toDouble();
      final lng = (item['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;
      final id = item['id'] as String? ?? '${lat}_$lng';
      markers.add(
        Marker(
          markerId: MarkerId(id),
          position: LatLng(lat, lng),
          infoWindow: InfoWindow(title: item['title'] as String? ?? ''),
        ),
      );
    }
    return markers;
  }

  LatLngBounds? _bounds() {
    final pts = widget.items
        .map((e) => (
              (e['lat'] as num?)?.toDouble(),
              (e['lng'] as num?)?.toDouble(),
            ))
        .where((p) => p.$1 != null && p.$2 != null)
        .map((p) => LatLng(p.$1!, p.$2!))
        .toList();
    if (pts.isEmpty) return null;

    double minLat = pts.first.latitude, maxLat = pts.first.latitude;
    double minLng = pts.first.longitude, maxLng = pts.first.longitude;
    for (final p in pts) {
      minLat = p.latitude < minLat ? p.latitude : minLat;
      maxLat = p.latitude > maxLat ? p.latitude : maxLat;
      minLng = p.longitude < minLng ? p.longitude : minLng;
      maxLng = p.longitude > maxLng ? p.longitude : maxLng;
    }
    return LatLngBounds(southwest: LatLng(minLat, minLng), northeast: LatLng(maxLat, maxLng));
  }

  @override
  Widget build(BuildContext context) {
    final bounds = _bounds();
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
              child: GoogleMap(
                initialCameraPosition: const CameraPosition(target: _lisbon, zoom: 12),
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                markers: _markers(),
                onMapCreated: (c) async {
                  _controller = c;
                  if (bounds != null) {
                    await c.animateCamera(CameraUpdate.newLatLngBounds(bounds, 60));
                  }
                },
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              top: 18,
              child: Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 12),
                  Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            )
            ,
            DraggableScrollableSheet(
              initialChildSize: 0.22,
              minChildSize: 0.14,
              maxChildSize: 0.56,
              builder: (context, scrollController) {
                final listItems = widget.items
                    .where((e) => (e['lat'] as num?) != null && (e['lng'] as num?) != null)
                    .toList();
                return Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(22), topRight: Radius.circular(22)),
                    border: Border.all(color: Theme.of(context).dividerTheme.color ?? Colors.black12),
                  ),
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                    itemCount: listItems.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final it = listItems[index];
                      final title = it['title'] as String? ?? '';
                      final subtitle = it['subtitle'] as String?;
                      final lat = (it['lat'] as num?)!.toDouble();
                      final lng = (it['lng'] as num?)!.toDouble();
                      return Card(
                        child: ListTile(
                          title: Text(title),
                          subtitle: subtitle == null ? null : Text(subtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await _controller?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(lat, lng), 15));
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

