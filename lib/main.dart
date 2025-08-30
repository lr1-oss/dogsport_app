import 'package:flutter/material.dart';
import 'screens/calendar_screen.dart';
import 'screens/map_screen.dart';
import 'screens/add_event_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/map_radius_screen.dart';
import 'services/event_update_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EventUpdateService.initialize();
  runApp(const IGPDogApp());
}

class IGPDogApp extends StatelessWidget {
  const IGPDogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IGP Events',
      theme: ThemeData(
        primarySwatch: Colors.blueGrey,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.blueGrey,
          foregroundColor: Colors.white,
        ),
      ),
      home: const HomeScreen(),
      routes: {
        '/map_with_radius': (context) {
          final args =
              ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>;
          return MapRadiusScreen(
            location: args['location'],
            radius: args['radius'],
            useCurrentLocation: args['useCurrentLocation'],
            currentPosition: args['currentPosition'],
          );
        },
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const CalendarScreen(),
    const MapScreen(),
    const AddEventScreen(),
    const SettingsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.blueGrey,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.event_note),
            label: 'Events',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Map'),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle),
            label: 'Add Event',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
