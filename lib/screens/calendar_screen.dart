import 'package:flutter/material.dart';
import '../models/event.dart';
import '../services/event_service.dart';
import '../services/filter_service.dart';
import '../widgets/organization_filter.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  List<Event> events = [];
  List<Event> filteredEvents = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() => isLoading = true);

    try {
      final firebaseEvents = await EventService.getEvents();
      if (firebaseEvents.isEmpty) {
        final awdfEvents = await EventService.scrapeAWDFEvents();
        await EventService.saveEventsToFirebase(awdfEvents);
        events = awdfEvents;
      } else {
        events = firebaseEvents;
      }
      _applyFilters();
    } catch (e) {
      print('Error loading events: $e');
      events = await EventService.getEvents();
      _applyFilters();
    }

    setState(() => isLoading = false);
  }

  void _applyFilters() {
    setState(() {
      filteredEvents = FilterService.filterEvents(events);
    });
  }

  Future<void> _scrapeNewEvents() async {
    setState(() => isLoading = true);

    final awdfEvents = await EventService.scrapeAWDFEvents();
    await EventService.saveEventsToFirebase(awdfEvents);

    setState(() {
      events = awdfEvents;
      _applyFilters();
      isLoading = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Scraped ${awdfEvents.length} AWDF events!')),
      );
    }
  }

  void _showFilterModal() {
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
        builder: (context, scrollController) => OrganizationFilterWidget(
          showAsModal: true,
          onFilterChanged: _applyFilters,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('IGP Events'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterModal,
            tooltip: 'Filter Organizations',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadEvents,
            tooltip: 'Refresh Events',
          ),
          IconButton(
            icon: const Icon(Icons.cloud_download),
            onPressed: _scrapeNewEvents,
            tooltip: 'Scrape Latest Events',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Summary Bar
          if (FilterService.getSelectedCount() <
              FilterService.allOrganizations.length)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.blue.shade50,
              child: Row(
                children: [
                  Icon(
                    Icons.filter_list,
                    size: 16,
                    color: Colors.blue.shade700,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Showing ${filteredEvents.length} events from ${FilterService.getSelectedCount()} organizations',
                    style: TextStyle(fontSize: 12, color: Colors.blue.shade700),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () {
                      FilterService.selectAll();
                      _applyFilters();
                    },
                    child: Text(
                      'Show All',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Events List
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredEvents.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: filteredEvents.length,
                    itemBuilder: (context, index) {
                      return Card(
                        child: ListTile(
                          title: Text(filteredEvents[index].title),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${filteredEvents[index].organization} • ${filteredEvents[index].formattedDate}',
                              ),
                              Text(
                                'Breeds: ${filteredEvents[index].eligibleBreeds.join(", ")}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                          trailing:
                              filteredEvents[index].awdfChampionshipQualifier
                              ? const Icon(Icons.star, color: Colors.orange)
                              : const Icon(Icons.event, color: Colors.blue),
                          onTap: () => _showEventDetails(filteredEvents[index]),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.event_busy, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            filteredEvents.isEmpty && events.isNotEmpty
                ? 'No events match your current filters'
                : 'No events found',
          ),
          const SizedBox(height: 8),
          if (filteredEvents.isEmpty && events.isNotEmpty)
            ElevatedButton.icon(
              icon: const Icon(Icons.filter_list_off),
              label: const Text('Clear Filters'),
              onPressed: () {
                FilterService.selectAll();
                _applyFilters();
              },
            )
          else
            ElevatedButton.icon(
              icon: const Icon(Icons.cloud_download),
              label: const Text('Scrape Events'),
              onPressed: _scrapeNewEvents,
            ),
        ],
      ),
    );
  }

  void _showEventDetails(Event event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(event.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${event.organization} • ${event.formattedDate}'),
            const SizedBox(height: 8),
            Text('📍 ${event.location}'),
            const SizedBox(height: 8),
            Text('🐕 Breeds: ${event.eligibleBreeds.join(", ")}'),
            const SizedBox(height: 8),
            if (event.awdfChampionshipQualifier)
              const Text(
                '⭐ AWDF Championship Qualifier',
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: 8),
            Text(event.description),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
