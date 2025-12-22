import 'package:flutter/material.dart';
import '../widgets/video_widget.dart';

class StoryDetail extends StatelessWidget {
  final String mediaUrl;
  final bool isVideo;
  final String text;

  const StoryDetail({
    super.key,
    required this.mediaUrl,
    required this.isVideo,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child:
                  isVideo
                      ? VideoWidget(videoUrl: mediaUrl)
                      : Image.network(mediaUrl, fit: BoxFit.contain),
            ),

            Positioned(
              top: 16,
              left: 16,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 32),
                onPressed: () => Navigator.pop(context),
              ),
            ),

            if (text.isNotEmpty)
              Positioned(
                bottom: 40,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    text,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
