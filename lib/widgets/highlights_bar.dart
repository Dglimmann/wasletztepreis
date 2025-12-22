import 'package:flutter/material.dart';

class HighlightsBar extends StatelessWidget {
  final List<String> highlights = [
    'BMW',
    'VW',
    'Opel',
    'Projekt A',
    'Projekt B',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: EdgeInsets.all(16),
      scrollDirection: Axis.horizontal,
      itemCount: highlights.length,
      separatorBuilder: (_, __) => SizedBox(width: 12),
      itemBuilder: (context, index) {
        return Column(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.grey[400],
              child: Text(
                highlights[index][0],
                style: TextStyle(fontSize: 24, color: Colors.white),
              ),
            ),
            SizedBox(height: 8),
            Text(highlights[index]),
          ],
        );
      },
    );
  }
}
