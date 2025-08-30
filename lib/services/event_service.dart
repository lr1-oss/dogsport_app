import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart';
import '../models/event.dart';

class EventService {
  static const Duration _requestTimeout = Duration(seconds: 30);
  static const Map<String, String> _defaultHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.5',
    'Accept-Encoding': 'gzip, deflate',
    'Connection': 'keep-alive',
    'Upgrade-Insecure-Requests': '1',
  };

  // Organization website URLs - you'll need to update these with actual URLs
  static const Map<String, OrganizationConfig> _organizationConfigs = {
    'DVG America': OrganizationConfig(
      baseUrl: 'https://www.dvg-america.com',
      eventsPath: '/events',
      selectors: EventSelectors(
        eventContainer: '.event-item',
        title: '.event-title',
        date: '.event-date',
        location: '.event-location',
        description: '.event-description',
      ),
    ),
    'AWMA': OrganizationConfig(
      baseUrl: 'https://www.workingmalinois.org',
      eventsPath: '/events',
      selectors: EventSelectors(
        eventContainer: '.event-listing',
        title: 'h3',
        date: '.date',
        location: '.location',
        description: '.description',
      ),
    ),
    'USCA': OrganizationConfig(
      baseUrl: 'https://www.germanshepherddog.com',
      eventsPath: '/events',
      selectors: EventSelectors(
        eventContainer: '.event-row',
        title: '.event-name',
        date: '.event-date',
        location: '.event-venue',
        description: '.event-details',
      ),
    ),
    // Add other organizations...
  };

  // Add the missing methods that calendar_screen.dart is looking for
  static Future<List<Event>> scrapeAWDFEvents() async {
    return await scrapeAllEvents();
  }

  static Future<void> saveEventsToFirebase(List<Event> events) async {
    // Implement Firebase saving logic or leave empty for now
    print('Saving ${events.length} events to Firebase');
    // TODO: Add Firebase implementation
  }

  static Future<List<Event>> getEvents({bool forceRefresh = false}) async {
    if (forceRefresh) {
      return await scrapeAllEvents();
    }

    // Try to load cached events first, fallback to scraping
    try {
      final cachedEvents = await _loadCachedEvents();
      if (cachedEvents.isNotEmpty &&
          !_isDataStale(cachedEvents.first.lastUpdated)) {
        return cachedEvents;
      }
    } catch (e) {
      print('Error loading cached events: $e');
    }

    return await scrapeAllEvents();
  }

  static Future<List<Event>> scrapeAllEvents() async {
    print('Scraping events from all AWDF member organizations...');
    List<Event> allEvents = [];

    for (final orgConfig in _organizationConfigs.entries) {
      try {
        print('Scraping ${orgConfig.key} events...');
        final events = await _scrapeOrganizationEvents(
          orgConfig.key,
          orgConfig.value,
        );
        allEvents.addAll(events);
        print('Found ${events.length} events from ${orgConfig.key}');

        // Add delay to be respectful to servers
        await Future.delayed(const Duration(seconds: 2));
      } catch (e) {
        print('Error scraping ${orgConfig.key}: $e');
        // Fallback to static data for this organization
        allEvents.addAll(_createFallbackEventsForOrg(orgConfig.key));
      }
    }

    // Add AWDF Championship (usually manually maintained)
    allEvents.add(_createAWDFChampionship());

    // Sort events by date
    allEvents.sort((a, b) => a.date.compareTo(b.date));

    // Cache the results
    await _cacheEvents(allEvents);

    print('Total events scraped: ${allEvents.length}');
    return allEvents;
  }

  static Future<List<Event>> _scrapeOrganizationEvents(
    String orgName,
    OrganizationConfig config,
  ) async {
    final events = <Event>[];

    try {
      final response = await http
          .get(
            Uri.parse('${config.baseUrl}${config.eventsPath}'),
            headers: _defaultHeaders,
          )
          .timeout(_requestTimeout);

      if (response.statusCode == 200) {
        final document = html_parser.parse(response.body);
        events.addAll(await _parseEventsFromHtml(document, orgName, config));
      } else {
        throw Exception('HTTP ${response.statusCode}: Failed to load events');
      }
    } catch (e) {
      print('Error scraping $orgName: $e');
      rethrow;
    }

    return events;
  }

  static Future<List<Event>> _parseEventsFromHtml(
    Document document,
    String orgName,
    OrganizationConfig config,
  ) async {
    final events = <Event>[];
    final eventElements = document.querySelectorAll(
      config.selectors.eventContainer,
    );

    for (final element in eventElements) {
      try {
        final event = await _parseEventElement(element, orgName, config);
        if (event != null) {
          events.add(event);
        }
      } catch (e) {
        print('Error parsing event element: $e');
        continue;
      }
    }

    return events;
  }

  static Future<Event?> _parseEventElement(
    Element element,
    String orgName,
    OrganizationConfig config,
  ) async {
    try {
      final titleElement = element.querySelector(config.selectors.title);
      final dateElement = element.querySelector(config.selectors.date);
      final locationElement = element.querySelector(config.selectors.location);
      final descriptionElement = element.querySelector(
        config.selectors.description,
      );

      if (titleElement == null || dateElement == null) {
        return null; // Skip events without required fields
      }

      final title = titleElement.text.trim();
      final dateText = dateElement.text.trim();
      final location = locationElement?.text.trim() ?? 'TBD';
      final description = descriptionElement?.text.trim() ?? '';

      // Parse date - you'll need to adapt this based on each site's date format
      final date = _parseDate(dateText);
      if (date == null) {
        print('Could not parse date: $dateText');
        return null;
      }

      // Extract coordinates if possible (you might need geocoding service)
      final coordinates = await _getCoordinatesForLocation(location);

      return Event(
        id: _generateEventId(orgName, title, date),
        title: title,
        organization: orgName,
        parentOrganization: 'AWDF',
        eligibleBreeds: _getEligibleBreedsForOrg(orgName),
        date: date,
        location: location,
        address: location, // You might want to extract more specific address
        eventType: _determineEventType(title),
        description: description,
        contactEmail: _getContactEmailForOrg(orgName),
        latitude: coordinates?.latitude ?? 0.0,
        longitude: coordinates?.longitude ?? 0.0,
        awdfChampionshipQualifier: _isChampionshipQualifier(title),
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      print('Error parsing event: $e');
      return null;
    }
  }

  static DateTime? _parseDate(String dateText) {
    // Common date patterns - add more as needed
    final patterns = [
      RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})'), // MM/DD/YYYY
      RegExp(r'(\d{4})-(\d{2})-(\d{2})'), // YYYY-MM-DD
      RegExp(r'(\w+)\s+(\d{1,2}),?\s+(\d{4})'), // Month DD, YYYY
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(dateText);
      if (match != null) {
        try {
          // Adapt parsing logic based on your needs
          if (pattern == patterns[0]) {
            // MM/DD/YYYY
            return DateTime(
              int.parse(match.group(3)!),
              int.parse(match.group(1)!),
              int.parse(match.group(2)!),
            );
          }
          // Add other date parsing logic...
        } catch (e) {
          continue;
        }
      }
    }

    return null;
  }

  static Future<Coordinates?> _getCoordinatesForLocation(
    String location,
  ) async {
    // You can implement geocoding here using a service like:
    // - Google Geocoding API
    // - Mapbox Geocoding API
    // - OpenStreetMap Nominatim
    // For now, return null and handle manually
    return null;
  }

  static String _generateEventId(String org, String title, DateTime date) {
    final cleanTitle = title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .replaceAll(RegExp(r'\s+'), '_');
    final cleanOrg = org.toLowerCase().replaceAll(' ', '_');
    return '${cleanOrg}_${cleanTitle}_${date.year}_${date.month}_${date.day}';
  }

  static List<String> _getEligibleBreedsForOrg(String orgName) {
    switch (orgName) {
      case 'DVG America':
        return ['All Breeds'];
      case 'AWMA':
        return [
          'Belgian Malinois',
          'Belgian Tervuren',
          'Belgian Groenendael',
          'Belgian Laekenois',
        ];
      case 'USCA':
        return ['German Shepherd'];
      case 'United Doberman Club':
        return ['Doberman Pinscher'];
      case 'US Boxer Association':
        return ['Boxer'];
      case 'US Rottweiler Club':
        return ['Rottweiler'];
      case 'Working Dutch Shepherd Association':
        return ['Dutch Shepherd'];
      default:
        return ['All Breeds'];
    }
  }

  static String _getContactEmailForOrg(String orgName) {
    const contacts = {
      'DVG America': 'info@dvg-america.com',
      'AWMA': 'info@workingmalinois.org',
      'USCA': 'info@germanshepherddog.com',
      'United Doberman Club': 'info@uniteddobermanclub.com',
      'US Boxer Association': 'info@americanboxerassociation.org',
      'US Rottweiler Club': 'info@usrottweilerclub.org',
      'Working Dutch Shepherd Association': 'info@workingdutchshepherd.org',
    };
    return contacts[orgName] ?? 'info@awdf.net';
  }

  static String _determineEventType(String title) {
    final lowerTitle = title.toLowerCase();
    if (lowerTitle.contains('national') ||
        lowerTitle.contains('championship')) {
      return 'Championship';
    } else if (lowerTitle.contains('regional')) {
      return 'Regional';
    } else {
      return 'Trial';
    }
  }

  static bool _isChampionshipQualifier(String title) {
    final lowerTitle = title.toLowerCase();
    return lowerTitle.contains('national') ||
        lowerTitle.contains('championship') ||
        lowerTitle.contains('qualifier');
  }

  // Caching functions
  static Future<void> _cacheEvents(List<Event> events) async {
    // Implement your caching strategy here
    // Could use SharedPreferences, SQLite, or file storage
    print('Caching ${events.length} events');
  }

  static Future<List<Event>> _loadCachedEvents() async {
    // Load from cache
    // Return empty list if no cache or cache is invalid
    return [];
  }

  static bool _isDataStale(DateTime? lastUpdated) {
    if (lastUpdated == null) return true;
    return DateTime.now().difference(lastUpdated).inHours > 24;
  }

  // Fallback methods (your existing static data)
  static List<Event> _createFallbackEventsForOrg(String orgName) {
    switch (orgName) {
      case 'DVG America':
        return _createDVGAmericaEvents();
      case 'AWMA':
        return _createAWMAEvents();
      case 'USCA':
        return _createUSCAEvents();
      // Add other organizations...
      default:
        return [];
    }
  }

  // Keep your existing static data methods as fallbacks
  static List<Event> _createDVGAmericaEvents() {
    // Your existing implementation
    return [];
  }

  static List<Event> _createAWMAEvents() {
    // Your existing implementation
    return [];
  }

  static List<Event> _createUSCAEvents() {
    // Your existing implementation
    return [];
  }

  static Event _createAWDFChampionship() {
    return Event(
      id: 'awdf_championship_2025',
      title: 'AWDF IGP Championship 2025',
      organization: 'AWDF',
      parentOrganization: 'AWDF',
      eligibleBreeds: ['All AWDF Member Breeds'],
      date: DateTime(2025, 4, 12),
      location: 'Hilmar, CA',
      address: 'Hilmar High School Stadium',
      eventType: 'Championship',
      description:
          'The premier AWDF Championship. Open to qualifiers from all AWDF member organizations.',
      contactEmail: 'championship@awdf.net',
      latitude: 37.4089,
      longitude: -120.8496,
      awdfChampionshipQualifier: false,
      lastUpdated: DateTime.now(),
    );
  }
}

// Configuration classes
class OrganizationConfig {
  final String baseUrl;
  final String eventsPath;
  final EventSelectors selectors;

  const OrganizationConfig({
    required this.baseUrl,
    required this.eventsPath,
    required this.selectors,
  });
}

class EventSelectors {
  final String eventContainer;
  final String title;
  final String date;
  final String location;
  final String description;

  const EventSelectors({
    required this.eventContainer,
    required this.title,
    required this.date,
    required this.location,
    required this.description,
  });
}

class Coordinates {
  final double latitude;
  final double longitude;

  const Coordinates(this.latitude, this.longitude);
}
