// lib/services/username_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class UsernameService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CollectionReference usersRef = FirebaseFirestore.instance.collection(
    'users',
  );

  /// Prüft, ob ein Username dem Muster entspricht (Variante 2)
  /// erlaubt: Buchstaben, Zahlen, Punkt und Unterstrich
  /// keine führenden/trailenden Punkte/Underscores, keine '..'
  bool validateUsername(String username) {
    if (username.length < 3) return false;
    final pattern = r'^(?![._])(?!.*[._]{2})[A-Za-z0-9._]+(?<![._])$';
    final reg = RegExp(pattern);
    return reg.hasMatch(username);
  }

  /// Prüft in Firestore, ob username_lower bereits existiert.
  /// Liefert true = verfügbar, false = belegt.
  Future<bool> isUsernameAvailable(String username) async {
    final lower = username.toLowerCase();
    final query =
        await usersRef
            .where('username_lowercase', isEqualTo: lower)
            .limit(1)
            .get();
    return query.docs.isEmpty;
  }
}
