import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/media_view.dart';

class MessageBubble extends StatelessWidget {
  final Map<String, dynamic> msg;
  final bool isMine;

  const MessageBubble({super.key, required this.msg, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final type = msg['type'] ?? 'text';
    final align = isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start;

    final bubbleColor = isMine ? Colors.blueAccent : Colors.grey.shade200;

    final textColor = isMine ? Colors.white : Colors.black87;

    return Column(
      crossAxisAlignment: align,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 300),
          padding: const EdgeInsets.all(10),
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: _buildContent(type, textColor),
        ),

        Padding(
          padding: const EdgeInsets.only(left: 10, right: 10),
          child: Text(
            _formatTimestamp(msg['timestamp']),
            style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // CONTENT BUILDER
  // ------------------------------------------------------------

  Widget _buildContent(String type, Color textColor) {
    switch (type) {
      case "image":
        return _buildImage();
      case "video":
        return _buildVideo();
      case "post":
        return _sharedContent("Beitrag");
      case "car":
        return _sharedContent("Auto");
      case "profile":
        return _sharedContent("Profil");
      default:
        return Text(
          msg['text'] ?? "",
          style: TextStyle(color: textColor, fontSize: 15),
        );
    }
  }

  // ------------------------------------------------------------
  // IMAGE
  // ------------------------------------------------------------

  Widget _buildImage() {
    final url = msg['mediaUrl'] ?? "";

    if (url.isEmpty) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: MediaView(
        url: url,
        type: "image",
        width: 220,
        height: 220,
        fit: BoxFit.cover,
      ),
    );
  }

  // ------------------------------------------------------------
  // VIDEO
  // ------------------------------------------------------------

  Widget _buildVideo() {
    final url = msg['mediaUrl'] ?? "";
    if (url.isEmpty) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: MediaView(
        url: url,
        type: "video",
        width: 230,
        height: 220,
        fit: BoxFit.cover,
        autoPlay: false,
        loop: false,
        showControls: true,
      ),
    );
  }

  // ------------------------------------------------------------
  // SHARED CONTENT (Post / Auto / Profil)
  // ------------------------------------------------------------

  Widget _sharedContent(String label) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.link, size: 20, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "$label gesendet",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // TIMESTAMP
  // ------------------------------------------------------------

  String _formatTimestamp(dynamic ts) {
    try {
      if (ts == null) return "";

      DateTime dt;

      if (ts is int) {
        dt = DateTime.fromMillisecondsSinceEpoch(ts);
      } else if (ts is DateTime) {
        dt = ts;
      } else {
        dt = ts.toDate();
      }

      final h = dt.hour.toString().padLeft(2, "0");
      final m = dt.minute.toString().padLeft(2, "0");

      return "$h:$m";
    } catch (e) {
      return "";
    }
  }
}
