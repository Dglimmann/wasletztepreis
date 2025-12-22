import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final usernameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final password2Ctrl = TextEditingController();

  bool isLoading = false;

  Future<void> register() async {
    final username = usernameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final password = passwordCtrl.text.trim();
    final password2 = password2Ctrl.text.trim();

    if (username.isEmpty || email.isEmpty || password.isEmpty) {
      return showError("Bitte alle Felder ausfüllen.");
    }

    if (password != password2) {
      return showError("Die Passwörter stimmen nicht überein.");
    }

    try {
      setState(() => isLoading = true);

      // Account erstellen
      UserCredential cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      // User in Firestore speichern
      await FirebaseFirestore.instance
          .collection("users")
          .doc(cred.user!.uid)
          .set({
            "uid": cred.user!.uid,
            "username": username,
            "email": email,
            "createdAt": DateTime.now(),
          });

      if (!mounted) return;

      // Zurück zum Login
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      showError(e.message ?? "Registrierung fehlgeschlagen.");
      setState(() => isLoading = false);
    }
  }

  void showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.grey.shade100,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Account erstellen ✨",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),

              SizedBox(height: 10),
              Text(
                "Lege deinen neuen Account an.",
                style: TextStyle(color: Colors.grey.shade700),
              ),

              SizedBox(height: 40),

              // Username
              TextField(
                controller: usernameCtrl,
                decoration: InputDecoration(
                  labelText: "Benutzername",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              SizedBox(height: 20),

              // Email
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: "E-Mail",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              SizedBox(height: 20),

              // Password
              TextField(
                controller: passwordCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Passwort",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              SizedBox(height: 20),

              // Password repeat
              TextField(
                controller: password2Ctrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Passwort wiederholen",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              SizedBox(height: 30),

              // Register Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    backgroundColor: Colors.amber.shade700,
                  ),
                  onPressed: isLoading ? null : register,
                  child:
                      isLoading
                          ? SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                          : Text(
                            "Registrieren",
                            style: TextStyle(fontSize: 17),
                          ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
