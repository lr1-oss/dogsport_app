import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapRadiusScreen extends StatefulWidget {
  final String location;
  final double radius;
  final bool useCurrentLocation;
  final dynamic currentPosition;

  const MapRadiusScreen({
    super.key,
    required this.location,
    required this.radius,
    required this.useCurrentLocation,
    this.currentPosition,
  });

  @override
  State<MapRadiusScreen> createState() => _MapRadiusScreenState();
}

class _MapRadiusScreenState extends State<MapRadiusScreen> {
  GoogleMapController? _mapController;
  double _currentRadius = 50.0;
  Set<Circle> _circles = {};
  LatLng? _centerLocation;

  @override
  void initState() {
    super.initState();
    _currentRadius = widget.radius;
    _setCenterLocation();
  }

  void _setCenterLocation() {
    if (widget.useCurrentLocation && widget.currentPosition != null) {
      _centerLocation = LatLng(
        widget.currentPosition.latitude,
        widget.currentPosition.longitude,
      );
    } else {
      // Default to a sample location - in real app, geocode the address
      _centerLocation = const LatLng(39.8283, -98.5795); // Center of US
    }
    _updateCircle();
  }

  void _updateCircle() {
    if (_centerLocation == null) return;

    setState(() {
      _circles = {
        Circle(
          circleId: const CircleId('radius_circle'),
          center: _centerLocation!,
          radius: _currentRadius * 1609.34, // Convert miles to meters
          fillColor: Colors.blue.withOpacity(0.2),
          strokeColor: Colors.blue,
          strokeWidth: 2,
        ),
      };
    });
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    if (_centerLocation != null) {
      controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: _centerLocation!,
            zoom: _getZoomForRadius(_currentRadius),
          ),
        ),
      );
    }
  }

  double _getZoomForRadius(double radiusMiles) {
    // Calculate appropriate zoom level based on radius
    if (radiusMiles <= 10) return 12.0;
    if (radiusMiles <= 25) return 10.0;
    if (radiusMiles <= 50) return 9.0;
    if (radiusMiles <= 100) return 8.0;
    if (radiusMiles <= 200) return 7.0;
    return 6.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alert Radius Preview'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () {
              Navigator.pop(context, _currentRadius);
            },
            tooltip: 'Confirm Radius',
          ),
        ],
      ),
      body: Column(
        children: [
          // Radius Control
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.radio_button_unchecked),
                    const SizedBox(width: 8),
                    Text(
                      'Alert Radius: ${_currentRadius.toInt()} miles',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                Slider(
                  value: _currentRadius,
                  min: 5.0,
                  max: 500.0,
                  divisions: 99,
                  label: '${_currentRadius.toInt()} miles',
                  onChanged: (value) {
                    setState(() {
                      _currentRadius = value;
                    });
                    _updateCircle();

                    // Auto-adjust zoom
                    if (_mapController != null && _centerLocation != null) {
                      _mapController!.animateCamera(
                        CameraUpdate.newCameraPosition(
                          CameraPosition(
                            target: _centerLocation!,
                            zoom: _getZoomForRadius(_currentRadius),
                          ),
                        ),
                      );
                    }
                  },
                ),
                Text(
                  widget.useCurrentLocation
                      ? 'You will receive alerts for new events within this radius of your current location'
                      : 'You will receive alerts for new events within this radius of ${widget.location}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          // Map
          Expanded(
            child: _centerLocation == null
                ? const Center(child: CircularProgressIndicator())
                : GoogleMap(
                    onMapCreated: _onMapCreated,
                    initialCameraPosition: CameraPosition(
                      target: _centerLocation!,
                      zoom: _getZoomForRadius(_currentRadius),
                    ),
                    circles: _circles,
                    myLocationEnabled: widget.useCurrentLocation,
                    myLocationButtonEnabled: false,
                    mapType: MapType.normal,
                  ),
          ),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context, _currentRadius);
                    },
                    child: const Text('Set Alert Radius'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
