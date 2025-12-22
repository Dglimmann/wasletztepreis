import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'user_service.dart';

class HomeFeedService {
  static final _firestore = FirebaseFirestore.instance;

  /// Alle Posts der Followings laden
  static Future<List<Map<String, dynamic>>> loadHomeFeed() async {
    final followings = await UserService.getFollowings();

    if (followings.isEmpty) {
      return []; // leerer Feed = neue App = perfekt
    }

    final snap =
        await _firestore
            .collection("posts")
            .where("ownerId", whereIn: followings)
            .orderBy("timestamp", descending: true)
            .get();

    return snap.docs.map((doc) {
      final data = doc.data();
      data["id"] = doc.id;
      return data;
    }).toList();
  }
}
