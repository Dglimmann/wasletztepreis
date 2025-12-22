import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/save_service.dart';
import 'auto_detail_screen.dart';

class SavedCarsScreen extends StatelessWidget {
  const SavedCarsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<String>>(
        stream: SaveService.listenSavedCars(),

        builder: (context, favSnap) {
          if (!favSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final favIds = favSnap.data!;

          if (favIds.isEmpty) {
            return const Center(
              child: Text(
                "Noch keine Favoriten ❤️",
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          // Alle Autos laden, deren ID in savedCars ist
          return StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance
                    .collection("cars")
                    .where(FieldPath.documentId, whereIn: favIds)
                    .snapshots(),
            builder: (context, carSnap) {
              if (!carSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final cars = carSnap.data!.docs;

              if (cars.isEmpty) {
                return const Center(
                  child: Text("Keine gespeicherten Autos gefunden."),
                );
              }

              return ListView.builder(
                itemCount: cars.length,
                itemBuilder: (context, index) {
                  final doc = cars[index];
                  final data = doc.data() as Map<String, dynamic>;

                  final List images = (data['images'] as List?) ?? const [];
                  final firstImage = images.isNotEmpty ? images.first : null;

                  final title = data['title'] ?? "Fahrzeug";
                  final price = (data['price'] ?? 0).toDouble();
                  final brand = data['brand'] ?? "";
                  final model = data['model'] ?? "";

                  return ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child:
                          firstImage != null
                              ? Image.network(
                                firstImage,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                              )
                              : Container(
                                width: 60,
                                height: 60,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.directions_car),
                              ),
                    ),
                    title: Text("$title – ${price.toStringAsFixed(0)} €"),
                    subtitle: Text("$brand $model"),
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
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
