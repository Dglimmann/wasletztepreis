import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SaveService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static String get uid => _auth.currentUser!.uid;

  static String _key(String type, String id) => "${type}_$id";

  /// ✅ Prüfen ob gespeichert
  static Future<bool> isSaved(String type, String id) async {
    final doc =
        await _firestore
            .collection("users")
            .doc(uid)
            .collection("saved")
            .doc(_key(type, id))
            .get();

    return doc.exists;
  }

  /// ✅ Speichern
  static Future<void> save(String type, String id) async {
    await _firestore
        .collection("users")
        .doc(uid)
        .collection("saved")
        .doc(_key(type, id))
        .set({
          "type": type,
          "refId": id,
          "savedAt": FieldValue.serverTimestamp(),
        });
  }

  /// ✅ Entfernen
  static Future<void> remove(String type, String id) async {
    await _firestore
        .collection("users")
        .doc(uid)
        .collection("saved")
        .doc(_key(type, id))
        .delete();
  }

  /// ✅ Stream nur Autos
  static Stream<List<String>> listenSavedCars() {
    return _firestore
        .collection("users")
        .doc(uid)
        .collection("saved")
        .where("type", isEqualTo: "car")
        .snapshots()
        .map((snap) => snap.docs.map((e) => e["refId"].toString()).toList());
  }
}
