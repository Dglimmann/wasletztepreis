import 'package:flutter/material.dart';

class ReelsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 5,
      itemBuilder:
          (context, index) => ListTile(
            leading: Icon(Icons.play_circle_filled),
            title: Text('Reel ${index + 1}'),
            subtitle: Text('Kurzes Video zu Auto ${index + 1}'),
          ),
    );
  }
}
