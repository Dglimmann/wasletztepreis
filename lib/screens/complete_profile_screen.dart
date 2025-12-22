// lib/screens/complete_profile_screen.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/username_service.dart';
import 'main_screen.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({Key? key}) : super(key: key);

  @override
  _CompleteProfileScreenState createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _displayNameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  final _usernameService = UsernameService();
  final _usersRef = FirebaseFirestore.instance.collection('users');

  Timer? _debounce;
  String _usernameMessage = '';
  bool _usernameValid = false;
  bool _checkingUsername = false;

  bool _isSaving = false;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void dispose() {
    _debounce?.cancel();
    _displayNameCtrl.dispose();
    _usernameCtrl.dispose();
    _cityCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  void _onUsernameChanged(String value) {
    _debounce?.cancel();
    setState(() {
      _usernameMessage = '';
      _usernameValid = false;
    });

    if (value.trim().isEmpty) return;

    _debounce = Timer(const Duration(milliseconds: 600), () async {
      final input = value.trim();
      // 1) Validierungscheck lokal
      if (!_usernameService.validateUsername(input)) {
        setState(() {
          _usernameMessage =
              'Ungültiger Username (mind. 3 Zeichen, nur Buchstaben/Zahlen/._)';
          _usernameValid = false;
        });
        return;
      }

      // 2) Verfügbarkeit prüfen
      setState(() {
        _checkingUsername = true;
        _usernameMessage = 'Prüfe Verfügbarkeit...';
      });

      final available = await _usernameService.isUsernameAvailable(input);

      setState(() {
        _checkingUsername = false;
        if (available) {
          _usernameMessage = 'Username verfügbar ✓';
          _usernameValid = true;
        } else {
          _usernameMessage = 'Username bereits vergeben';
          _usernameValid = false;
        }
      });
    });
  }

  Future<void> _saveProfile() async {
    final displayName = _displayNameCtrl.text.trim();
    final username = _usernameCtrl.text.trim();
    final city = _cityCtrl.text.trim();
    final bio = _bioCtrl.text.trim();

    if (_currentUser == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Kein Nutzer angemeldet')));
      return;
    }

    if (displayName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte einen Anzeigenamen eingeben')),
      );
      return;
    }

    if (!_usernameService.validateUsername(username) || !_usernameValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte einen validen, freien Username')),
      );
      return;
    }

    try {
      setState(() => _isSaving = true);

      final uid = _currentUser!.uid;
      final usernameLower = username.toLowerCase();

      // Erzeuge den Nutzer-Datensatz in Firestore
      await _usersRef.doc(uid).set({
        'uid': uid,
        'email': _currentUser!.email,
        'displayName': displayName,
        'username': username,
        'username_lowercase': usernameLower,
        'city': city,
        'bio': bio,
        'profileImage': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Optional: set displayName in Firebase Auth profile
      await _currentUser!.updateDisplayName(displayName);

      // Navigiere in die App
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    } catch (e) {
      // Falls es trotz allem eine race-condition gab
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Fehler: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spacing = 16.0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil einrichten'),
        backgroundColor: Colors.amber.shade700,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _displayNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Anzeigename',
                hintText: 'z.B. Dustin',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: spacing),
            TextField(
              controller: _usernameCtrl,
              onChanged: _onUsernameChanged,
              decoration: InputDecoration(
                labelText: 'Username',
                hintText: 'z.B. dustin_official',
                border: const OutlineInputBorder(),
                suffixIcon:
                    _checkingUsername
                        ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                        : (_usernameValid
                            ? const Icon(Icons.check, color: Colors.green)
                            : null),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _usernameMessage,
                style: TextStyle(
                  color: _usernameValid ? Colors.green : Colors.red,
                ),
              ),
            ),
            SizedBox(height: spacing),
            TextField(
              controller: _cityCtrl,
              decoration: const InputDecoration(
                labelText: 'Stadt (optional)',
                hintText: 'z.B. Bremen',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: spacing),
            TextField(
              controller: _bioCtrl,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Bio (optional)',
                hintText: 'Kurz über dich',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: spacing * 1.5),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _isSaving ? null : _saveProfile,
                child:
                    _isSaving
                        ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : const Text('Profil erstellen'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
