import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/user_service.dart';
import 'tiktok_feed_screen.dart';
import '../helpers/open_reel.dart';
import 'auto_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _mapFilterType(String rawType) {
    switch (rawType) {
      case 'reel':
      case 'video':
        return 'reel';
      case 'auto':
        return 'auto';
      default:
        return 'image';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'WasLetztePreis',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
        ),
        elevation: 1,
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('posts')
                  .orderBy("timestamp", descending: true)
                  .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildEmptyFeed();
            }

            final docs = snapshot.data!.docs;

            return ListView.builder(
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final doc = docs[index];
                final post = doc.data() as Map<String, dynamic>;
                final ownerId = post["ownerId"] ?? "";
                final type = (post["type"] ?? "image") as String;

                return FutureBuilder<String>(
                  future: UserService.getUsername(ownerId),
                  builder: (context, userSnap) {
                    final username = userSnap.data ?? "Unbekannt";

                    return _buildPostCard(
                      context: context,
                      postId: doc.id,
                      postData: post,
                      username: username,
                      filterType: _mapFilterType(type),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyFeed() {
    return Center(
      child: Text(
        "Folge Nutzern, um Beiträge zu sehen 👀",
        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
      ),
    );
  }

  Widget _buildPostCard({
    required BuildContext context,
    required String postId,
    required Map<String, dynamic> postData,
    required String username,
    required String filterType,
  }) {
    final String imageUrl = (postData["imageUrl"] ?? "").toString();
    final String description = (postData["description"] ?? "").toString();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(username),
            trailing: const Icon(Icons.more_vert),
          ),
          if (imageUrl.isNotEmpty)
            GestureDetector(
              onTap: () {
                final type = postData["type"] ?? "image";

                if (type == "reel") {
                  // Video → Reel-Modus öffnen
                  ReelNavigator.openReel(context: context, postId: postId);
                } else if (type == "auto") {
                  // Auto → Auto-Detailseite öffnen
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => AutoDetailScreen(
                            carId: postId,
                            carData: postData,
                          ),
                    ),
                  );
                } else {
                  // Bild → aktuell nichts (kannst später fullscreen machen)
                }
              },

              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrl,
                  height: 300,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          if (description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(description),
            ),
        ],
      ),
    );
  }
}
