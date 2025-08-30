import "package:flutter/material.dart";
// import 'package:dogsport_app/services/event_update_service.dart'; // Uncomment and adjust if needed
import '../services/event_update_service.dart';

class AddEventScreen extends StatelessWidget {
  const AddEventScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Add Event Screen - Coming Soon"),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                print('🧪 Starting test update...');

                // Show loading indicator
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Testing update... check console'),
                  ),
                );

                // Run the test
                final success = await EventUpdateService.updateNow();

                // Show result
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Test successful!' : 'Test failed'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              },
              child: const Text('🧪 Test Auto-Update'),
            ),
          ],
        ),
      ),
    );
  }
}
