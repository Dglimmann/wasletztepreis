// lib/helpers/open_reel.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../screens/tiktok_feed_screen.dart';

class ReelNavigator {
  /// Öffnet den TikTokFeedScreen und startet direkt beim gewünschten Post.
  static Future<void> openReel({
    required BuildContext context,
    required String postId,
  }) async {
    // Prüfung: Post überhaupt vorhanden?
    final snap =
        await FirebaseFirestore.instance.collection("posts").doc(postId).get();

    if (!snap.exists) return;

    // Nur Reel / Video zulassen
    final data = snap.data()!;
    final type = data["type"];

    if (type != "reel") {
      // Falls man irgendwann Bilder zulassen will → hier ergänzen
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => TikTokFeedScreen(initialPostId: postId, filterType: "reel"),
      ),
    );
  }
}
