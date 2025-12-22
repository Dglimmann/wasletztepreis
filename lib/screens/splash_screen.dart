import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_screen.dart';
import 'main_screen.dart';
import 'complete_profile_screen.dart';

class SplashScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Firebase lädt noch
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: Colors.amber,
            body: Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }

        // Niemand eingeloggt → Login
        if (!snapshot.hasData) {
          return LoginScreen();
        }

        final user = snapshot.data!;

        // Jetzt Firestore-Check
        return FutureBuilder(
          future:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .get(),
          builder: (context, snap) {
            if (!snap.hasData) {
              return Scaffold(
                backgroundColor: Colors.amber,
                body: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              );
            }

            final doc = snap.data!;

            if (doc.exists) {
              return MainScreen();
            }

            return CompleteProfileScreen();
          },
        );
      },
    );
  }
}
