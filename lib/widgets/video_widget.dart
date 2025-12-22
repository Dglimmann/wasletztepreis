import 'package:flutter/material.dart';

class VideoWidget extends StatelessWidget {
  final String videoUrl;

  VideoWidget({required this.videoUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      height: 200,
      child: Center(
        child: Text(
          'Video-Link: $videoUrl',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}
