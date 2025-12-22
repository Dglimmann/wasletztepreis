import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TikTokActionButtons extends StatefulWidget {
  final String postId;
  final String ownerId;
  final String? ownerImage;
  final int initialLikes;

  const TikTokActionButtons({
    super.key,
    required this.postId,
    required this.ownerId,
    this.ownerImage,
    this.initialLikes = 0,
  });

  @override
  State<TikTokActionButtons> createState() => _TikTokActionButtonsState();
}

class _TikTokActionButtonsState extends State<TikTokActionButtons> {
  bool isLiked = false;
  int likeCount = 0;

  @override
  void initState() {
    super.initState();
    likeCount = widget.initialLikes;
    _loadLikeState();
  }

  Future<void> _loadLikeState() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final doc =
        await FirebaseFirestore.instance
            .collection("posts")
            .doc(widget.postId)
            .collection("likes")
            .doc(uid)
            .get();

    if (mounted) {
      setState(() => isLiked = doc.exists);
    }
  }

  Future<void> _toggleLike() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final ref = FirebaseFirestore.instance
        .collection("posts")
        .doc(widget.postId)
        .collection("likes")
        .doc(uid);

    if (isLiked) {
      await ref.delete();
      setState(() {
        isLiked = false;
        likeCount--;
      });
    } else {
      await ref.set({"likedAt": FieldValue.serverTimestamp()});
      setState(() {
        isLiked = true;
        likeCount++;
      });
    }
  }

  void _openCommentsSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.8,
          child: Center(child: Text("Kommentare kommen später 😊")),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 12,
      bottom: 80,
      child: Column(
        children: [
          // Profilbild
          GestureDetector(
            onTap: () {},
            child: CircleAvatar(
              radius: 22,
              backgroundImage:
                  widget.ownerImage != null
                      ? NetworkImage(widget.ownerImage!)
                      : null,
              child:
                  widget.ownerImage == null ? const Icon(Icons.person) : null,
            ),
          ),
          const SizedBox(height: 16),

          // Like Button
          GestureDetector(
            onTap: _toggleLike,
            child: Column(
              children: [
                Icon(
                  isLiked ? Icons.favorite : Icons.favorite_border,
                  size: 34,
                  color: isLiked ? Colors.red : Colors.white,
                ),
                const SizedBox(height: 4),
                Text(
                  likeCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Kommentar Button
          GestureDetector(
            onTap: _openCommentsSheet,
            child: Column(
              children: const [
                Icon(Icons.chat_bubble_outline, size: 32, color: Colors.white),
                SizedBox(height: 4),
                Text(
                  "Kommentare",
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Save Button (Optional später)
          GestureDetector(
            onTap: () {},
            child: Column(
              children: const [
                Icon(Icons.bookmark_border, size: 32, color: Colors.white),
                SizedBox(height: 4),
                Text(
                  "Speichern",
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
