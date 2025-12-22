import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../widgets/post_grid.dart';
import '../services/chat_service.dart';
import '../chat/chat_screen.dart';
import 'saved_cars_screen.dart';
import '../widgets/media_view.dart';
import 'saved_main_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String viewedUserId;

  const ProfileScreen({super.key, required this.viewedUserId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('users')
              .doc(widget.viewedUserId)
              .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;

        if (data == null) {
          return const Scaffold(
            body: Center(child: Text("Benutzer existiert nicht")),
          );
        }

        final isOwnProfile = currentUserId == widget.viewedUserId;

        final username = data["username"] ?? "Unbekannt";
        final profileImage = data["profileImage"] as String?;

        final followers = List<String>.from(data["followers"] ?? []);
        final following = List<String>.from(data["following"] ?? []);

        final isFollowing = followers.contains(currentUserId);

        return Scaffold(
          appBar: AppBar(title: Text(username)),
          body: ListView(
            children: [
              const SizedBox(height: 20),

              Center(
                child: ClipOval(
                  child: MediaView(
                    url: profileImage,
                    type: "image",
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Center(
                child: Text(
                  username,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildCount("Follower", followers.length),
                  const SizedBox(width: 30),
                  _buildCount("Folgt", following.length),
                ],
              ),

              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isOwnProfile)
                    ElevatedButton(
                      onPressed: () {},
                      child: const Text("Profil bearbeiten"),
                    ),
                  if (!isOwnProfile)
                    ElevatedButton(
                      onPressed: () => _toggleFollow(isFollowing),
                      child: Text(isFollowing ? "Following" : "Follow"),
                    ),
                  const SizedBox(width: 12),
                  if (!isOwnProfile)
                    ElevatedButton(
                      onPressed: _openChat,
                      child: const Text("Nachricht"),
                    ),
                  if (isOwnProfile)
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SavedMainScreen(),
                          ),
                        );
                      },
                      child: const Text("Favoriten"),
                    ),
                ],
              ),

              const SizedBox(height: 30),
              const Divider(height: 1),

              const SizedBox(height: 15),
              const Center(
                child: Text(
                  "Beiträge",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 15),

              SizedBox(
                height: 600,
                child: PostsGrid(userIdFilter: widget.viewedUserId),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _toggleFollow(bool isFollowing) async {
    final userRef = FirebaseFirestore.instance.collection("users");

    if (isFollowing) {
      await userRef.doc(widget.viewedUserId).update({
        "followers": FieldValue.arrayRemove([currentUserId]),
      });
      await userRef.doc(currentUserId).update({
        "following": FieldValue.arrayRemove([widget.viewedUserId]),
      });
    } else {
      await userRef.doc(widget.viewedUserId).update({
        "followers": FieldValue.arrayUnion([currentUserId]),
      });
      await userRef.doc(currentUserId).update({
        "following": FieldValue.arrayUnion([widget.viewedUserId]),
      });
    }
  }

  Future<void> _openChat() async {
    final chatId = await ChatHelper.openOrCreateChat(
      currentUserId,
      widget.viewedUserId,
    );

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => ChatScreen(
              chatId: chatId,
              currentUserId: currentUserId,
              otherUserId: widget.viewedUserId,
            ),
      ),
    );
  }

  Widget _buildCount(String label, int count) {
    return Column(
      children: [
        Text(
          "$count",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        Text(label, style: const TextStyle(fontSize: 14, color: Colors.grey)),
      ],
    );
  }
}
