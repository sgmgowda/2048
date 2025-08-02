// tabs/history_tab.dart
import 'package:flutter/material.dart';
import '../utils/preferences.dart';
import 'package:intl/intl.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final history = Preferences.scoreHistory;
    final dateFormatter = DateFormat('MMM d, yyyy – HH:mm');

    return Scaffold(
      appBar: AppBar(title: const Text('Score History')),
      body: ListView.builder(
        itemCount: history.length,
        itemBuilder: (context, index) {
          final parts = history[index].split('|');
          final date = DateTime.parse(parts[0]);
          final score = parts[1];
          return ListTile(
            leading: const Icon(Icons.star),
            title: Text('Score: $score'),
            subtitle: Text(dateFormatter.format(date)),
          );
        },
      ),
    );
  }
}