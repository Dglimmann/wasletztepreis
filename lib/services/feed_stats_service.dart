// lib/services/feed_stats_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FeedStatsService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static String? get currentUid => _auth.currentUser?.uid;

  /// Wird aufgerufen, wenn ein Post "wirklich" gesehen wurde
  /// z.B. im TikTok-Feed beim Page-Wechsel
  static Future<void> logView({
    required String postId,
    required String ownerId,
    required String type, // "image" | "reel" | "auto" | ...
    String? brand,
  }) async {
    final uid = currentUid;
    if (uid == null) return;

    final docRef = _db
        .collection('users')
        .doc(uid)
        .collection('feedStats')
        .doc('general');

    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final data = snap.data() as Map<String, dynamic>? ?? {};

      final totalViews = (data['totalViews'] ?? 0) as int;
      final reelViews = (data['reelViews'] ?? 0) as int;
      final autoViews = (data['autoViews'] ?? 0) as int;
      final imageViews = (data['imageViews'] ?? 0) as int;

      final Map<String, dynamic> brandViews = Map<String, dynamic>.from(
        data['brandViews'] ?? {},
      );

      if (brand != null && brand.trim().isNotEmpty) {
        final key = brand.trim();
        final current = (brandViews[key] ?? 0) as int;
        brandViews[key] = current + 1;
      }

      tx.set(docRef, {
        'totalViews': totalViews + 1,
        'reelViews': reelViews + (type == 'reel' ? 1 : 0),
        'autoViews': autoViews + (type == 'auto' ? 1 : 0),
        'imageViews': imageViews + (type == 'image' ? 1 : 0),
        'brandViews': brandViews,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  /// Stats für Algorithmus
  static Future<Map<String, dynamic>> getUserStats(String uid) async {
    final doc =
        await _db
            .collection('users')
            .doc(uid)
            .collection('feedStats')
            .doc('general')
            .get();

    if (!doc.exists) return {};

    final data = doc.data() ?? {};
    final Map<String, dynamic> brandViews = Map<String, dynamic>.from(
      data['brandViews'] ?? {},
    );

    return {
      'totalViews': data['totalViews'] ?? 0,
      'reelViews': data['reelViews'] ?? 0,
      'autoViews': data['autoViews'] ?? 0,
      'imageViews': data['imageViews'] ?? 0,
      'brandViews': brandViews,
    };
  }
}
