import 'package:flutter/material.dart';
import '../services/user_service.dart';

class PostCard extends StatelessWidget {
  final String postId;
  final String ownerId;
  final String imageUrl;
  final String description;

  const PostCard({
    super.key,
    required this.postId,
    required this.ownerId,
    required this.imageUrl,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder(
            future: UserService.getUserById(ownerId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const ListTile(
                  leading: CircleAvatar(child: Icon(Icons.person)),
                  title: Text("Lädt..."),
                );
              }

              final user = snapshot.data as Map<String, dynamic>;

              final username = user["username"] ?? ownerId.substring(0, 6);

              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(username),
                trailing: const Icon(Icons.more_vert),
              );
            },
          ),

          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              imageUrl,
              height: 300,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),

          Padding(padding: const EdgeInsets.all(10), child: Text(description)),
        ],
      ),
    );
  }
}
