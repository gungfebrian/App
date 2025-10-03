import 'package:flutter/material.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  // Mock data for pull-up history
  final List<Map<String, String>> pullUpHistory = const [
    {
      'date': 'October 3, 2025',
      'count': '15 Pull Ups',
      'duration': '2 min 30 sec',
    },
    {
      'date': 'October 2, 2025',
      'count': '12 Pull Ups',
      'duration': '2 min 15 sec',
    },
    {
      'date': 'October 1, 2025',
      'count': '10 Pull Ups',
      'duration': '1 min 50 sec',
    },
    {
      'date': 'September 29, 2025',
      'count': '18 Pull Ups',
      'duration': '3 min 05 sec',
    },
    {
      'date': 'September 28, 2025',
      'count': '14 Pull Ups',
      'duration': '2 min 45 sec',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: pullUpHistory.length,
      itemBuilder: (context, index) {
        final session = pullUpHistory[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF1976D2),
              foregroundColor: Colors.white,
              child: Icon(Icons.fitness_center),
            ),
            title: Text(
              session['count']!,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${session['date']!} - Duration: ${session['duration']!}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Can navigate to a detailed view of the session
            },
          ),
        );
      },
    );
  }
}
