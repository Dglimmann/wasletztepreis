import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'auto_detail_screen.dart';

class AutoMarketScreen extends StatefulWidget {
  const AutoMarketScreen({super.key});

  @override
  State<AutoMarketScreen> createState() => _AutoMarketScreenState();
}

class _AutoMarketScreenState extends State<AutoMarketScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() {
        _searchText = _searchCtrl.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // --- FIX: universelle Zahl-Konvertierung ---
  int parseInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString().replaceAll('.0', '')) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // --- Suchfeld ---
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Suchen…',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance
                    .collection('cars')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text(
                    'Noch keine Autos gelistet',
                    style: TextStyle(color: Colors.grey),
                  ),
                );
              }

              final docs = snapshot.data!.docs;

              // --- Clientseitig filtern ---
              final filtered =
                  docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final title =
                        (data['title'] ?? '').toString().toLowerCase();
                    final brand =
                        (data['brand'] ?? '').toString().toLowerCase();
                    final model =
                        (data['model'] ?? '').toString().toLowerCase();
                    final location =
                        (data['location'] ?? '').toString().toLowerCase();

                    if (_searchText.isEmpty) return true;

                    return title.contains(_searchText) ||
                        brand.contains(_searchText) ||
                        model.contains(_searchText) ||
                        location.contains(_searchText);
                  }).toList();

              if (filtered.isEmpty) {
                return const Center(
                  child: Text(
                    'Keine Treffer 👀',
                    style: TextStyle(color: Colors.grey),
                  ),
                );
              }

              return ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final doc = filtered[index];
                  final data = doc.data() as Map<String, dynamic>;

                  final List images =
                      (data['images'] as List?) ?? const <dynamic>[];
                  final String? firstImage =
                      images.isNotEmpty ? images.first as String? : null;

                  final title = data['title'] ?? 'Fahrzeug';
                  final brand = data['brand'] ?? '';
                  final model = data['model'] ?? '';
                  final price = (data['price'] ?? 0).toDouble();
                  final location = data['location'] ?? 'Unbekannt';

                  // --- FIX: Immer integer ---
                  final int kilometers = parseInt(data['kilometers']);
                  final int power = parseInt(data['power']);
                  final int year = parseInt(data['year']);

                  return InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (_) => AutoDetailScreen(
                                carId: doc.id,
                                carData: data,
                              ),
                        ),
                      );
                    },
                    child: Card(
                      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          // Bild links
                          ClipRRect(
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(12),
                            ),
                            child:
                                firstImage != null
                                    ? Image.network(
                                      firstImage,
                                      width: 130,
                                      height: 110,
                                      fit: BoxFit.cover,
                                    )
                                    : Container(
                                      width: 130,
                                      height: 110,
                                      color: Colors.grey.shade200,
                                      child: const Icon(
                                        Icons.directions_car,
                                        size: 40,
                                        color: Colors.grey,
                                      ),
                                    ),
                          ),

                          // Infos rechts
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$brand $model',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${price.toStringAsFixed(0)} €',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$kilometers km • $power PS • $year',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on,
                                        size: 14,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 2),
                                      Expanded(
                                        child: Text(
                                          location,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
