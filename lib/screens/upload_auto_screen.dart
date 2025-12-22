import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart' as firebase_storage;
import 'package:cloud_firestore/cloud_firestore.dart';

class UploadAutoScreen extends StatefulWidget {
  const UploadAutoScreen({super.key});

  @override
  State<UploadAutoScreen> createState() => _UploadAutoScreenState();
}

class _UploadAutoScreenState extends State<UploadAutoScreen> {
  bool _loading = false;

  // --- Textfelder ---
  final TextEditingController titleCtrl = TextEditingController();
  final TextEditingController priceCtrl = TextEditingController();
  final TextEditingController descCtrl = TextEditingController();
  final TextEditingController locationCtrl = TextEditingController();
  final TextEditingController kmCtrl = TextEditingController();
  final TextEditingController powerCtrl = TextEditingController();
  final TextEditingController yearCtrl = TextEditingController();
  final TextEditingController brandCtrl = TextEditingController();
  final TextEditingController modelCtrl = TextEditingController();
  final TextEditingController tuvCtrl = TextEditingController();

  // --- Dropdowns ---
  String fuelType = 'Benzin';
  String transmission = 'Schalter';
  String bodyType = 'Limousine';

  bool unfallfrei = true;
  bool privateOwner = true;

  List<File> images = [];
  File? videoFile;

  final ImagePicker _picker = ImagePicker();

  Future<void> pickImages() async {
    final picked = await _picker.pickMultiImage();
    if (picked != null && picked.isNotEmpty) {
      setState(() {
        images = picked.map((e) => File(e.path)).toList();
      });
    }
  }

  Future<void> pickVideo() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        videoFile = File(picked.path);
      });
    }
  }

  Future<void> uploadAuto() async {
    if (titleCtrl.text.isEmpty || priceCtrl.text.isEmpty || images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Titel, Preis und mind. 1 Bild sind nötig'),
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      // --- Bilder hochladen ---
      final List<String> imageUrls = [];
      for (final img in images) {
        final path =
            'cars/$uid/images/${DateTime.now().millisecondsSinceEpoch}_${img.hashCode}.jpg';
        final ref = firebase_storage.FirebaseStorage.instance.ref().child(path);
        await ref.putFile(img);
        final url = await ref.getDownloadURL();
        imageUrls.add(url);
      }

      // --- Optional: Video hochladen ---
      String? videoUrl;
      if (videoFile != null) {
        final vPath =
            'cars/$uid/videos/${DateTime.now().millisecondsSinceEpoch}_${videoFile.hashCode}.mp4';
        final vRef = firebase_storage.FirebaseStorage.instance.ref().child(
          vPath,
        );
        await vRef.putFile(videoFile!);
        videoUrl = await vRef.getDownloadURL();
      }

      final double price =
          double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0;
      final int kilometers = int.tryParse(kmCtrl.text) ?? 0;
      final int power = int.tryParse(powerCtrl.text) ?? 0;
      final int year = int.tryParse(yearCtrl.text) ?? 0;

      await FirebaseFirestore.instance.collection('cars').add({
        'ownerId': uid,
        'title': titleCtrl.text.trim(),
        'brand': brandCtrl.text.trim(),
        'model': modelCtrl.text.trim(),
        'price': price,
        'description': descCtrl.text.trim(),
        'location': locationCtrl.text.trim(),
        'images': imageUrls,
        'videoUrl': videoUrl,
        'kilometers': kilometers,
        'power': power,
        'year': year,
        'fuelType': fuelType,
        'transmission': transmission,
        'bodyType': bodyType,
        'tuvUntil': tuvCtrl.text.trim(),
        'unfallfrei': unfallfrei,
        'privateOwner': privateOwner,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Fehler beim Hochladen: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imagePreview =
        images.isEmpty
            ? Container(
              height: 160,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Icon(Icons.directions_car, size: 40, color: Colors.grey),
              ),
            )
            : SizedBox(
              height: 160,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: images.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      images[index],
                      width: 200,
                      height: 160,
                      fit: BoxFit.cover,
                    ),
                  );
                },
              ),
            );

    return Scaffold(
      appBar: AppBar(title: const Text('Auto hochladen')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // --- Bilder ---
            imagePreview,
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: pickImages,
                icon: const Icon(Icons.photo_library),
                label: Text('Bilder auswählen (${images.length})'),
              ),
            ),

            // --- Video optional ---
            Row(
              children: [
                TextButton.icon(
                  onPressed: pickVideo,
                  icon: const Icon(Icons.videocam),
                  label: const Text('Video hinzufügen (optional)'),
                ),
                if (videoFile != null)
                  const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Icon(Icons.check_circle, color: Colors.green),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // --- Basisdaten ---
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Titel (z. B. BMW 335i Stage 2)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: brandCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Marke',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: modelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Modell',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Preis (€)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: locationCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ort',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: kmCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Kilometerstand',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: powerCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Leistung (PS)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: yearCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Erstzulassung (Jahr)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: tuvCtrl,
                    decoration: const InputDecoration(
                      labelText: 'TÜV bis',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // --- Dropdowns ---
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: fuelType,
                    decoration: const InputDecoration(
                      labelText: 'Kraftstoff',
                      border: OutlineInputBorder(),
                    ),
                    items:
                        const [
                              'Benzin',
                              'Diesel',
                              'Hybrid',
                              'Elektro',
                              'LPG',
                              'Sonstiges',
                            ]
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                    onChanged: (v) => setState(() => fuelType = v ?? fuelType),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: transmission,
                    decoration: const InputDecoration(
                      labelText: 'Getriebe',
                      border: OutlineInputBorder(),
                    ),
                    items:
                        const ['Schalter', 'Automatik', 'Halbautomatik']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                    onChanged:
                        (v) => setState(() => transmission = v ?? transmission),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            DropdownButtonFormField<String>(
              value: bodyType,
              decoration: const InputDecoration(
                labelText: 'Fahrzeugtyp',
                border: OutlineInputBorder(),
              ),
              items:
                  const [
                        'Limousine',
                        'Kombi',
                        'Coupé',
                        'Cabrio',
                        'SUV',
                        'Kleinwagen',
                        'Sportwagen',
                        'Van',
                        'Pickup',
                        'Sonstiges',
                      ]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
              onChanged: (v) => setState(() => bodyType = v ?? bodyType),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(
                labelText: 'Beschreibung',
                border: OutlineInputBorder(),
              ),
              maxLines: 4,
            ),

            const SizedBox(height: 10),

            SwitchListTile(
              title: const Text('Unfallfrei'),
              value: unfallfrei,
              onChanged: (v) => setState(() => unfallfrei = v),
            ),
            SwitchListTile(
              title: const Text('Privatverkauf'),
              value: privateOwner,
              onChanged: (v) => setState(() => privateOwner = v),
            ),

            const SizedBox(height: 20),

            _loading
                ? const CircularProgressIndicator()
                : SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: uploadAuto,
                    child: const Text('Auto hochladen'),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
