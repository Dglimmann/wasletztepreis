import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '/chat/chat_screen.dart';

class ChatListScreen extends StatelessWidget {
  final String currentUserId;
  const ChatListScreen({super.key, required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Chats"), centerTitle: true),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('chats')
                .where('members', arrayContains: currentUserId)
                .orderBy('lastMessageTime', descending: true)
                .snapshots(),
        builder: (context, snapshot) {
          // Wenn wirklich was schief geht → trotzdem freundliche Message
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                "Noch keine Chats 📨\nStarte eine Konversation!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "Noch keine Chats 📨\nStarte eine Konversation!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          final chats = snapshot.data!.docs;

          return ListView.builder(
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              final List members = chat['members'];

              final String otherUserId = members.firstWhere(
                (id) => id != currentUserId,
              );

              return FutureBuilder<DocumentSnapshot>(
                future:
                    FirebaseFirestore.instance
                        .collection('users')
                        .doc(otherUserId)
                        .get(),
                builder: (context, userSnap) {
                  if (!userSnap.hasData) {
                    return const ListTile(
                      title: Text("Lädt..."),
                      leading: CircleAvatar(child: Icon(Icons.person)),
                    );
                  }

                  final userData =
                      userSnap.data!.data() as Map<String, dynamic>? ?? {};

                  final username = userData['username'] ?? "Unbekannt";
                  final imageUrl = userData['profileImageUrl'] ?? "";
                  final lastMessage = chat['lastMessage'] ?? "Chat geöffnet";
                  final lastMessageTime = chat['lastMessageTime'];

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage:
                          imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
                      child: imageUrl.isEmpty ? const Icon(Icons.person) : null,
                    ),
                    title: Text(username),
                    subtitle: Text(
                      lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing:
                        lastMessageTime != null
                            ? Text(
                              _formatTime(lastMessageTime),
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            )
                            : null,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (_) => ChatScreen(
                                chatId: chat.id,
                                currentUserId: currentUserId,
                                otherUserId: otherUserId,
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

  String _formatTime(Timestamp timestamp) {
    final dt = timestamp.toDate();
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return "Jetzt";
    if (diff.inMinutes < 60) return "${diff.inMinutes} min";
    if (diff.inHours < 24) return "${diff.inHours} h";
    return "${dt.day}.${dt.month}.${dt.year}";
  }
}
