import 'package:flutter/material.dart';

/// The backend has no /memory endpoint yet, so this screen intentionally
/// does not show or store anything. It will be wired once the endpoint exists.
class MemoryScreen extends StatelessWidget {
  const MemoryScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Memory')),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Not connected yet.\n\nThe database has a `memories` table, but the backend does not expose a memory endpoint, so saving, editing and deleting memories is not available. Conversation history can be managed from the Chat tab.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}
