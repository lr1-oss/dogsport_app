import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../widgets/organization_filter.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _locationController = TextEditingController();
  double _alertRadius = 50.0; // miles
  bool _alertsEnabled = true;
  bool _useCurrentLocation = false;
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _getCurrentLocation();
  }

  Future<void> _loadSettings() async {
    // TODO: Load from shared preferences
    setState(() {
      _locationController.text = "Your City, State";
      _alertRadius = 50.0;
      _alertsEnabled = true;
    });
  }

  Future<void> _saveSettings() async {
    // TODO: Save to shared preferences
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Settings saved!')));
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

  void _showRadiusOnMap() {
    Navigator.pushNamed(
      context,
      '/map_with_radius',
      arguments: {
        'location': _locationController.text,
        'radius': _alertRadius,
        'useCurrentLocation': _useCurrentLocation,
        'currentPosition': _currentPosition,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveSettings,
            tooltip: 'Save Settings',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Location Alerts Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text(
                        'Location Alerts',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Enable/Disable Alerts
                  SwitchListTile(
                    title: const Text('Enable Event Alerts'),
                    subtitle: const Text(
                      'Get notified of new events in your area',
                    ),
                    value: _alertsEnabled,
                    onChanged: (value) {
                      setState(() => _alertsEnabled = value);
                    },
                  ),

                  if (_alertsEnabled) ...[
                    const Divider(),

                    // Use Current Location Toggle
                    SwitchListTile(
                      title: const Text('Use Current Location'),
                      subtitle: const Text(
                        'Use GPS location instead of manual entry',
                      ),
                      value: _useCurrentLocation,
                      onChanged: (value) {
                        setState(() => _useCurrentLocation = value);
                      },
                    ),

                    const SizedBox(height: 16),

                    // Manual Location Input
                    if (!_useCurrentLocation) ...[
                      TextField(
                        controller: _locationController,
                        decoration: const InputDecoration(
                          labelText: 'Location',
                          hintText: 'Enter city, state or ZIP code',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Current Location Display
                    if (_useCurrentLocation && _currentPosition != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.gps_fixed, color: Colors.green.shade600),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Using Current Location'),
                                Text(
                                  '${_currentPosition!.latitude.toStringAsFixed(4)}, ${_currentPosition!.longitude.toStringAsFixed(4)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Radius Slider
                    Row(
                      children: [
                        const Icon(Icons.radio_button_unchecked),
                        const SizedBox(width: 8),
                        Text('Alert Radius: ${_alertRadius.toInt()} miles'),
                      ],
                    ),
                    Slider(
                      value: _alertRadius,
                      min: 5.0,
                      max: 500.0,
                      divisions: 99,
                      label: '${_alertRadius.toInt()} miles',
                      onChanged: (value) {
                        setState(() => _alertRadius = value);
                      },
                    ),

                    const SizedBox(height: 16),

                    // Preview on Map Button
                    ElevatedButton.icon(
                      icon: const Icon(Icons.map),
                      label: const Text('Preview Radius on Map'),
                      onPressed: _showRadiusOnMap,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Notification Preferences Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications, color: Colors.orange),
                      const SizedBox(width: 8),
                      Text(
                        'Notification Preferences',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  CheckboxListTile(
                    title: const Text('New Events'),
                    subtitle: const Text(
                      'When new events are added in your radius',
                    ),
                    value: true,
                    onChanged: (value) {},
                  ),

                  CheckboxListTile(
                    title: const Text('Event Reminders'),
                    subtitle: const Text('Reminders for upcoming events'),
                    value: true,
                    onChanged: (value) {},
                  ),

                  CheckboxListTile(
                    title: const Text('AWDF Championship'),
                    subtitle: const Text(
                      'Updates about AWDF Championship events',
                    ),
                    value: true,
                    onChanged: (value) {},
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // App Preferences Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.settings, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        'App Preferences',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  ListTile(
                    title: const Text('Distance Units'),
                    subtitle: const Text('Miles'),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () {
                      // TODO: Show distance units picker
                    },
                  ),

                  ListTile(
                    title: const Text('Event Display'),
                    subtitle: const Text('Show all organizations'),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () {
                      // TODO: Show organization filter
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Organization Filter Section
          OrganizationFilterWidget(
            onFilterChanged: () {
              // Filter changes are handled automatically
            },
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }
}
