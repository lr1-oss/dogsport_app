import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/event.dart';
import '../services/event_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  List<Event> _events = [];
  Set<Marker> _markers = {};
  bool _isLoading = true;
  Position? _currentPosition;
  LatLngBounds? _currentBounds;
  List<Event> _visibleEvents = [];

  // Default map center (center of USA)
  static const LatLng _defaultCenter = LatLng(39.8283, -98.5795);

  void _onCameraMove(CameraPosition position) {
    // This will be called when the map moves/zooms
  }

  void _onCameraIdle() async {
    if (_mapController != null) {
      final bounds = await _mapController!.getVisibleRegion();
      setState(() {
        _currentBounds = bounds;
        _visibleEvents = _events.where((event) {
          final eventLatLng = LatLng(event.latitude, event.longitude);
          return _isPointInBounds(eventLatLng, bounds);
        }).toList();
      });
    }
  }

  bool _isPointInBounds(LatLng point, LatLngBounds bounds) {
    return point.latitude >= bounds.southwest.latitude &&
        point.latitude <= bounds.northeast.latitude &&
        point.longitude >= bounds.southwest.longitude &&
        point.longitude <= bounds.northeast.longitude;
  }

  void _showEventsInView() {
    _showEventsListModal();
  }

  void _showEventsListModal() {
    final eventsToShow = _visibleEvents.isNotEmpty ? _visibleEvents : _events;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Events in View (${eventsToShow.length})',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: eventsToShow.length,
                itemBuilder: (context, index) {
                  final event = eventsToShow[index];
                  return ListTile(
                    leading: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: event.eventTypeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    title: Text(event.title),
                    subtitle: Text(
                      '${event.location} • ${event.formattedDate}',
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _showEventDetails(event);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadEventsAndMarkers();
    _getCurrentLocation();
  }

  Future<void> _loadEventsAndMarkers() async {
    setState(() => _isLoading = true);

    try {
      final events = await EventService.getEvents();
      final markers = <Marker>{};

      for (Event event in events) {
        markers.add(
          Marker(
            markerId: MarkerId(event.id),
            position: LatLng(event.latitude, event.longitude),
            infoWindow: InfoWindow(
              title: event.title,
              snippet: '${event.organization} • ${event.formattedDate}',
            ),
            icon: _getMarkerIcon(event.eventType),
            onTap: () => _showEventDetails(event),
          ),
        );
      }

      setState(() {
        _events = events;
        _markers = markers;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading events for map: $e');
      setState(() => _isLoading = false);
    }
  }

  BitmapDescriptor _getMarkerIcon(String eventType) {
    switch (eventType.toLowerCase()) {
      case 'championship':
        return BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueOrange,
        );
      case 'trial':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue);
      case 'training':
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
      default:
        return BitmapDescriptor.defaultMarker;
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final permission = await Permission.location.request();
      if (permission.isGranted) {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        setState(() => _currentPosition = position);
      }
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  Future<void> _centerOnUserLocation() async {
    if (_currentPosition != null && _mapController != null) {
      await _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(
              _currentPosition!.latitude,
              _currentPosition!.longitude,
            ),
            zoom: 10.0,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Location not available')));
    }
  }

  void _showAllEvents() {
    if (_events.isNotEmpty && _mapController != null) {
      // Calculate bounds for all event locations
      double minLat = _events.first.latitude;
      double maxLat = _events.first.latitude;
      double minLng = _events.first.longitude;
      double maxLng = _events.first.longitude;

      for (Event event in _events) {
        minLat = minLat < event.latitude ? minLat : event.latitude;
        maxLat = maxLat > event.latitude ? maxLat : event.latitude;
        minLng = minLng < event.longitude ? minLng : event.longitude;
        maxLng = maxLng > event.longitude ? maxLng : event.longitude;
      }

      _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat - 0.5, minLng - 0.5),
            northeast: LatLng(maxLat + 0.5, maxLng + 0.5),
          ),
          100.0, // padding
        ),
      );
    }
  }

  void _showEventDetails(Event event) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    event.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: event.eventTypeColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    event.eventType,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${event.organization} • ${event.formattedDate}'),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16),
                const SizedBox(width: 4),
                Expanded(child: Text(event.location)),
              ],
            ),
            const SizedBox(height: 16),
            Text(event.description),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.directions),
                    label: const Text('Directions'),
                    onPressed: () => _getDirections(event),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.info),
                    label: const Text('Details'),
                    onPressed: () {
                      Navigator.pop(context);
                      // Switch to Events tab to show full details
                      // This would require passing a callback from parent
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _getDirections(Event event) {
    // TODO: Integrate with maps app for directions
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Opening directions to ${event.location}...')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Map'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _centerOnUserLocation,
            tooltip: 'My Location',
          ),
          IconButton(
            icon: const Icon(Icons.zoom_out_map),
            onPressed: _showAllEvents,
            tooltip: 'Show All Events',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadEventsAndMarkers,
            tooltip: 'Refresh Events',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : GoogleMap(
              onMapCreated: _onMapCreated,
              onCameraMove: _onCameraMove,
              onCameraIdle: _onCameraIdle,
              initialCameraPosition: const CameraPosition(
                target: _defaultCenter,
                zoom: 4.0,
              ),
              markers: _markers,
              myLocationEnabled: true,
              myLocationButtonEnabled: false, // We have our own button
              mapType: MapType.normal,
              onTap: (position) {
                // Hide any open info windows when tapping on map
              },
            ),
      floatingActionButton: _events.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showEventsInView,
              icon: const Icon(Icons.list),
              label: Text('${_visibleEvents.length} Events'),
            )
          : null,
    );
  }
}
