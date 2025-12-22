import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UploadStoryScreen extends StatefulWidget {
  const UploadStoryScreen({super.key});

  @override
  State<UploadStoryScreen> createState() => _UploadStoryScreenState();
}

class _UploadStoryScreenState extends State<UploadStoryScreen> {
  File? _media;
  bool _isVideo = false;
  bool _loading = false;

  final TextEditingController _textCtrl = TextEditingController();

  Future<void> pickMedia(bool video) async {
    final picker = ImagePicker();
    final picked =
        await (video
            ? picker.pickVideo(source: ImageSource.gallery)
            : picker.pickImage(source: ImageSource.gallery));

    if (picked != null) {
      setState(() {
        _media = File(picked.path);
        _isVideo = video;
      });
    }
  }

  Future<void> uploadStory() async {
    if (_media == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Bitte ein Bild oder Video auswählen.")),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Nicht eingeloggt.");

      final uid = user.uid;
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();

      final storageRef = FirebaseStorage.instance.ref().child(
        "stories/$uid/$timestamp.${_isVideo ? 'mp4' : 'jpg'}",
      );

      await storageRef.putFile(_media!);
      final url = await storageRef.getDownloadURL();

      await FirebaseFirestore.instance.collection("stories").add({
        "ownerId": uid,
        "mediaUrl": url,
        "isVideo": _isVideo,
        "text": _textCtrl.text.trim(),
        "timestamp": FieldValue.serverTimestamp(),
        "expiresAt": Timestamp.fromDate(
          DateTime.now().add(const Duration(hours: 24)),
        ),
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
          appBar: AppBar(title: const Text("Story hochladen")),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _media == null
                    ? Column(
                      children: [
                        ElevatedButton(
                          onPressed: () => pickMedia(false),
                          child: const Text("Bild auswählen"),
                        ),
                        ElevatedButton(
                          onPressed: () => pickMedia(true),
                          child: const Text("Video auswählen"),
                        ),
                      ],
                    )
                    : _isVideo
                    ? const Icon(Icons.videocam, size: 80, color: Colors.grey)
                    : Image.file(_media!, height: 250, fit: BoxFit.cover),

                const SizedBox(height: 20),

                TextField(
                  controller: _textCtrl,
                  decoration: const InputDecoration(
                    labelText: "Optionaler Text",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),

                const SizedBox(height: 30),

                ElevatedButton(
                  onPressed: _loading ? null : uploadStory,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  child: const Text("Story hochladen"),
                ),
              ],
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
