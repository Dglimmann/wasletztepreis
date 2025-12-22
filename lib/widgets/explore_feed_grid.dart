import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../screens/video_player_screen.dart';

class ExploreFeedGrid extends StatelessWidget {
  final String searchFilter;
  const ExploreFeedGrid({super.key, required this.searchFilter});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection("posts")
              .orderBy("createdAt", descending: true)
              .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        // Filter anwenden
        final filtered =
            docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final text = (data["description"] ?? "").toString().toLowerCase();
              final user = (data["ownerName"] ?? "").toString().toLowerCase();

              if (searchFilter.isEmpty) return true;

              return text.contains(searchFilter) || user.contains(searchFilter);
            }).toList();

        if (filtered.isEmpty) {
          return const Center(
            child: Text(
              "Keine Treffer 👀",
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(3),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, // Instagram-Style
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
            childAspectRatio: 1,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final post = filtered[index].data() as Map<String, dynamic>;

            final isVideo = post["isVideo"] == true;
            final thumb = post["thumbnailUrl"] ?? post["imageUrl"];

            return GestureDetector(
              onTap: () {
                if (isVideo) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => VideoPlayerScreen(videoUrl: post["videoUrl"]),
                    ),
                  );
                }
              },
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.network(
                      thumb,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, __, ___) =>
                              Container(color: Colors.grey.shade300),
                    ),
                  ),

                  // Play Icon overlay
                  if (isVideo)
                    const Positioned.fill(
                      child: Center(
                        child: Icon(
                          Icons.play_circle_fill_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
