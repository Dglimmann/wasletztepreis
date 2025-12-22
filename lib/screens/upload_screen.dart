// lib/screens/upload_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _loading = false;

  // Textfelder
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  final kmCtrl = TextEditingController();
  final psCtrl = TextEditingController();
  final yearCtrl = TextEditingController();
  final locationCtrl = TextEditingController();

  // Auswahl-Felder
  String? fuelType;
  String? bodyType;
  String? transmission;
  String? tuv;
  bool unfallfrei = true;

  // Media
  List<File> images = [];
  File? videoFile;

  final picker = ImagePicker();

  Future<void> pickImages() async {
    final picked = await picker.pickMultiImage(imageQuality: 80);
    if (picked != null && picked.isNotEmpty) {
      setState(() {
        images.addAll(picked.map((e) => File(e.path)));
      });
    }
  }

  Future<void> pickVideo() async {
    final pick = await picker.pickVideo(source: ImageSource.gallery);
    if (pick != null) {
      setState(() => videoFile = File(pick.path));
    }
  }

  // Upload zu Firebase
  Future<String> _uploadFile(File file, String path) async {
    final ref = FirebaseStorage.instance.ref().child(path);
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Bitte mindestens 1 Bild hochladen.")),
      );
      return;
    }

    setState(() => _loading = true);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      // 🔥 1) Medien hochladen
      List<String> imageUrls = [];
      for (int i = 0; i < images.length; i++) {
        final url = await _uploadFile(
          images[i],
          "cars/$uid/${DateTime.now().millisecondsSinceEpoch}_$i.jpg",
        );
        imageUrls.add(url);
      }

      String? videoUrl;
      if (videoFile != null) {
        videoUrl = await _uploadFile(
          videoFile!,
          "cars/$uid/video_${DateTime.now().millisecondsSinceEpoch}.mp4",
        );
      }

      // 🔥 2) Firestore speichern
      await FirebaseFirestore.instance.collection("cars").add({
        "ownerId": uid,
        "title": titleCtrl.text.trim(),
        "description": descCtrl.text.trim(),
        "price": double.tryParse(priceCtrl.text) ?? 0,
        "kilometers": int.tryParse(kmCtrl.text) ?? 0,
        "power": int.tryParse(psCtrl.text) ?? 0,
        "year": int.tryParse(yearCtrl.text) ?? 0,
        "fuelType": fuelType,
        "bodyType": bodyType,
        "transmission": transmission,
        "tuvUntil": tuv,
        "unfallfrei": unfallfrei,
        "location": locationCtrl.text.trim(),
        "images": imageUrls,
        "videoUrl": videoUrl,
        "createdAt": FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("Upload error: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Fehler beim Hochladen: $e")));
      }
    }

    if (mounted) setState(() => _loading = false);
  }

  // UI Builder
  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items:
          items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Auto hochladen"), elevation: 0.5),
      body:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // Titel
                      TextFormField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          labelText: "Titel",
                          border: OutlineInputBorder(),
                        ),
                        validator:
                            (v) =>
                                v == null || v.isEmpty ? "Titel angeben" : null,
                      ),
                      const SizedBox(height: 12),

                      // Beschreibung
                      TextFormField(
                        controller: descCtrl,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: "Beschreibung",
                          border: OutlineInputBorder(),
                        ),
                      ),

                      _sectionTitle("Technische Daten"),

                      TextFormField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Preis (€)",
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: kmCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Kilometerstand",
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: psCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: "PS",
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: yearCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: "Baujahr",
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      _dropdown(
                        label: "Kraftstoff",
                        value: fuelType,
                        items: [
                          "Benzin",
                          "Diesel",
                          "Hybrid",
                          "Elektro",
                          "LPG",
                          "CNG",
                        ],
                        onChanged: (v) => setState(() => fuelType = v),
                      ),
                      const SizedBox(height: 12),

                      _dropdown(
                        label: "Karosserie",
                        value: bodyType,
                        items: [
                          "Limousine",
                          "Kombi",
                          "SUV",
                          "Coupé",
                          "Cabrio",
                          "Kleinwagen",
                          "Van",
                          "Transporter",
                          "Pick-Up",
                        ],
                        onChanged: (v) => setState(() => bodyType = v),
                      ),
                      const SizedBox(height: 12),

                      _dropdown(
                        label: "Getriebe",
                        value: transmission,
                        items: ["Automatik", "Manuell"],
                        onChanged: (v) => setState(() => transmission = v),
                      ),
                      const SizedBox(height: 12),

                      _dropdown(
                        label: "TÜV gültig bis",
                        value: tuv,
                        items: ["2024", "2025", "2026", "2027"],
                        onChanged: (v) => setState(() => tuv = v),
                      ),

                      SwitchListTile(
                        title: const Text("Unfallfrei"),
                        value: unfallfrei,
                        onChanged: (v) => setState(() => unfallfrei = v),
                      ),

                      _sectionTitle("Standort"),

                      TextFormField(
                        controller: locationCtrl,
                        decoration: const InputDecoration(
                          labelText: "Ort / PLZ",
                          border: OutlineInputBorder(),
                        ),
                      ),

                      _sectionTitle("Bilder hinzufügen"),

                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          ...images.map(
                            (file) => ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                file,
                                width: 90,
                                height: 90,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: pickImages,
                            child: Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: Colors.grey.shade300,
                              ),
                              child: const Icon(Icons.add_a_photo, size: 30),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      _sectionTitle("Video hinzufügen (optional)"),

                      videoFile == null
                          ? OutlinedButton.icon(
                            onPressed: pickVideo,
                            icon: const Icon(Icons.video_file),
                            label: const Text("Video wählen"),
                          )
                          : ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: double.infinity,
                              height: 200,
                              color: Colors.black12,
                              child: Stack(
                                children: [
                                  Center(
                                    child: Text(
                                      "Video ausgewählt",
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 10,
                                    top: 10,
                                    child: IconButton(
                                      icon: const Icon(Icons.close),
                                      onPressed:
                                          () =>
                                              setState(() => videoFile = null),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                      const SizedBox(height: 30),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: Colors.deepPurple,
                          ),
                          child: const Text(
                            "Inserat veröffentlichen",
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
    );
  }
}
