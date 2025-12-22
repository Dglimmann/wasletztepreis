import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  /// Aktuell eingeloggte User ID
  static String get uid => _auth.currentUser!.uid;

  // ---------------------------------------------------------
  // 🟢 FOLGEN & ENTFOLGEN
  // ---------------------------------------------------------

  /// Benutzer folgen
  static Future<void> followUser(String targetUserId) async {
    await _firestore.collection("users").doc(uid).update({
      "followings": FieldValue.arrayUnion([targetUserId]),
    });
  }

  /// Benutzer entfolgen
  static Future<void> unfollowUser(String targetUserId) async {
    await _firestore.collection("users").doc(uid).update({
      "followings": FieldValue.arrayRemove([targetUserId]),
    });
  }

  /// Liste aller Followings auslesen
  static Future<List<String>> getFollowings() async {
    final snap = await _firestore.collection("users").doc(uid).get();
    return List<String>.from(snap.data()?["followings"] ?? []);
  }

  // ---------------------------------------------------------
  // 🟢 USER-DATEN
  // ---------------------------------------------------------

  /// Gesamte User-Daten laden
  static Future<Map<String, dynamic>?> getUserData(String userId) async {
    final snap = await _firestore.collection("users").doc(userId).get();
    return snap.data();
  }

  // ---------------------------------------------------------
  // 🟢 FEHLENDES getUsername() → FÜR HomeScreen
  // ---------------------------------------------------------

  static Future<String> getUsername(String userId) async {
    try {
      final doc = await _firestore.collection("users").doc(userId).get();

      if (!doc.exists) return "Unbekannt";

      final data = doc.data()!;
      return data["username"] ?? "Unbekannt";
    } catch (e) {
      return "Unbekannt";
    }
  }

  static Future<Map<String, dynamic>?> getUserById(String userId) async {
    final snap = await _firestore.collection("users").doc(userId).get();
    return snap.data();
  }
}
