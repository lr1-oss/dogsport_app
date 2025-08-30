import 'dart:io';
import 'package:flutter/material.dart';
import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'event_service.dart';

/// Background service that automatically updates event data daily
class EventUpdateService {
  static const String _updateTaskName = 'daily_event_update';
  static const String _lastManualUpdateKey = 'last_manual_update';

  /// Initialize the background update service
  /// Call this once when your app starts
  static Future<void> initialize() async {
    await Workmanager().initialize(
      _backgroundTask,
      isInDebugMode: false, // Set to true during development
    );

    // Schedule daily updates at 6 AM
    await scheduleDailyUpdates();
  }

  /// Schedule daily updates (call this when app starts)
  static Future<void> scheduleDailyUpdates() async {
    // Cancel existing tasks
    await Workmanager().cancelByUniqueName(_updateTaskName);

    // Schedule daily update
    await Workmanager().registerPeriodicTask(
      _updateTaskName,
      _updateTaskName,
      frequency: const Duration(hours: 24),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: false,
        requiresCharging: false,
        requiresDeviceIdle: false,
        requiresStorageNotLow: false,
      ),
      initialDelay: _calculateInitialDelay(),
      backoffPolicy: BackoffPolicy.linear,
      backoffPolicyDelay: const Duration(minutes: 30),
    );

    print('Scheduled daily event updates at 6:00 AM');
  }

  /// Calculate delay until 6 AM tomorrow
  static Duration _calculateInitialDelay() {
    final now = DateTime.now();
    var nextUpdate = DateTime(now.year, now.month, now.day, 6, 0); // 6 AM today

    // If it's already past 6 AM, schedule for tomorrow
    if (now.isAfter(nextUpdate)) {
      nextUpdate = nextUpdate.add(const Duration(days: 1));
    }

    final delay = nextUpdate.difference(now);
    print('Next automatic update scheduled for: $nextUpdate');
    return delay;
  }

  /// Manual update - call this when user pulls to refresh
  static Future<bool> updateNow() async {
    try {
      print('Starting manual event update...');

      final events = await EventService.scrapeAllEvents();

      // Save timestamp of manual update
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _lastManualUpdateKey,
        DateTime.now().toIso8601String(),
      );

      print('Manual update completed: ${events.length} events found');
      return true;
    } catch (e) {
      print('Manual update failed: $e');
      return false;
    }
  }

  /// Check if a manual update was recent (within last 2 hours)
  static Future<bool> wasRecentlyUpdatedManually() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastUpdateString = prefs.getString(_lastManualUpdateKey);
      if (lastUpdateString == null) return false;

      final lastUpdate = DateTime.parse(lastUpdateString);
      return DateTime.now().difference(lastUpdate).inHours < 2;
    } catch (e) {
      return false;
    }
  }

  /// Get last update time for display in UI
  static Future<DateTime?> getLastUpdateTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastUpdateString = prefs.getString(
        'last_update',
      ); // From EventScrapingService
      if (lastUpdateString != null) {
        return DateTime.parse(lastUpdateString);
      }
    } catch (e) {
      print('Error getting last update time: $e');
    }
    return null;
  }

  /// Stop automatic updates (call when user disables background updates)
  static Future<void> stopAutomaticUpdates() async {
    await Workmanager().cancelByUniqueName(_updateTaskName);
    print('Automatic updates stopped');
  }

  /// Resume automatic updates
  static Future<void> resumeAutomaticUpdates() async {
    await scheduleDailyUpdates();
  }
}

/// The background task that runs daily
/// This function runs in isolation, so it can't access your app's state
void _backgroundTask() {
  Workmanager().executeTask((task, inputData) async {
    print('Background task started: $task');

    try {
      switch (task) {
        case 'daily_event_update':
          // Update events in background
          final events = await EventService.scrapeAllEvents();
          print('Background update completed: ${events.length} events');

          // You could send a local notification here if events were updated
          // await _sendUpdateNotification(events.length);

          return Future.value(true);
        default:
          print('Unknown background task: $task');
          return Future.value(false);
      }
    } catch (e) {
      print('Background task failed: $e');
      return Future.value(false);
    }
  });
}

/// Widget helper for showing update status in UI
class UpdateStatusWidget extends StatefulWidget {
  @override
  _UpdateStatusWidgetState createState() => _UpdateStatusWidgetState();
}

class _UpdateStatusWidgetState extends State<UpdateStatusWidget> {
  DateTime? _lastUpdate;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _loadLastUpdateTime();
  }

  Future<void> _loadLastUpdateTime() async {
    final lastUpdate = await EventUpdateService.getLastUpdateTime();
    setState(() {
      _lastUpdate = lastUpdate;
    });
  }

  Future<void> _manualUpdate() async {
    if (_isUpdating) return;

    setState(() {
      _isUpdating = true;
    });

    final success = await EventUpdateService.updateNow();

    if (success) {
      await _loadLastUpdateTime();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Events updated successfully!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Update failed. Using cached data.'),
          backgroundColor: Colors.orange,
        ),
      );
    }

    setState(() {
      _isUpdating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_lastUpdate != null)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              'Last updated: ${_formatUpdateTime(_lastUpdate!)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),

        ElevatedButton.icon(
          onPressed: _isUpdating ? null : _manualUpdate,
          icon: _isUpdating
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh),
          label: Text(_isUpdating ? 'Updating...' : 'Refresh Events'),
        ),
      ],
    );
  }

  String _formatUpdateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }
}
