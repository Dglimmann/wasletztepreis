import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UploadPostScreen extends StatefulWidget {
  const UploadPostScreen({super.key});

  @override
  State<UploadPostScreen> createState() => _UploadPostScreenState();
}

class _UploadPostScreenState extends State<UploadPostScreen> {
  File? _image;
  final TextEditingController _descCtrl = TextEditingController();
  bool _loading = false;

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() => _image = File(picked.path));
    }
  }

  Future<void> uploadPost() async {
    if (_image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Bitte ein Bild auswählen.")),
      );
      return;
    }

    if (_descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Beschreibung fehlt.")));
      return;
    }

    setState(() => _loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Nicht eingeloggt.");

      final uid = user.uid;
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();

      // Upload Image
      final storageRef = FirebaseStorage.instance.ref().child(
        "posts/$uid/$timestamp.jpg",
      );

      await storageRef.putFile(_image!);
      final imageUrl = await storageRef.getDownloadURL();

      // Save Firestore
      await FirebaseFirestore.instance.collection("posts").add({
        "ownerId": uid,
        "imageUrl": imageUrl,
        "description": _descCtrl.text.trim(),
        "timestamp": FieldValue.serverTimestamp(),
        "likes": 0,
        "commentsCount": 0,
        "privateOwner": false,
      });

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Fehler: $e")));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(title: const Text("Post hochladen")),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _image == null
                      ? ElevatedButton(
                        onPressed: pickImage,
                        child: const Text("Bild auswählen"),
                      )
                      : ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          _image!,
                          height: 250,
                          fit: BoxFit.cover,
                        ),
                      ),

                  const SizedBox(height: 20),

                  TextField(
                    controller: _descCtrl,
                    decoration: const InputDecoration(
                      labelText: "Beschreibung",
                      hintText: "Schreib etwas über dein Auto...",
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),

                  const SizedBox(height: 30),

                  ElevatedButton(
                    onPressed: _loading ? null : uploadPost,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: const Text("Hochladen"),
                  ),
                ],
              ),
            ),
          ),
        ),

        if (_loading)
          Container(
            color: Colors.black54,
            child: const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          ),
      ],
    );
  }
}
