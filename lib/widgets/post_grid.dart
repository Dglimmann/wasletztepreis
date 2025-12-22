// lib/widgets/post_grid.dart
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../widgets/media_view.dart';
import '../screens/tiktok_feed_screen.dart';
import '../screens/auto_detail_screen.dart';

class PostsGrid extends StatefulWidget {
  final String? userIdFilter;
  final String? searchFilter;

  const PostsGrid({super.key, this.userIdFilter, this.searchFilter});

  @override
  State<PostsGrid> createState() => _PostsGridState();
}

class _PostsGridState extends State<PostsGrid> {
  final int pageSize = 18;
  bool isLoading = true;
  bool isLoadingMore = false;
  bool hasMore = true;

  List<DocumentSnapshot> posts = [];
  DocumentSnapshot? lastDoc;

  @override
  void initState() {
    super.initState();
    loadInitial();
  }

  // ------------------------------------------------------------
  // INITIAL LADEN
  // ------------------------------------------------------------
  Future<void> loadInitial() async {
    setState(() => isLoading = true);

    Query q = FirebaseFirestore.instance
        .collection("posts")
        .orderBy("timestamp", descending: true)
        .limit(pageSize);

    if (widget.userIdFilter != null) {
      q = FirebaseFirestore.instance
          .collection("posts")
          .where("ownerId", isEqualTo: widget.userIdFilter)
          .orderBy("timestamp", descending: true)
          .limit(pageSize);
    }

    final snap = await q.get();

    posts = snap.docs;
    lastDoc = snap.docs.isNotEmpty ? snap.docs.last : null;
    hasMore = snap.docs.length == pageSize;

    runFeedAlgorithm();

    setState(() => isLoading = false);
  }

  // ------------------------------------------------------------
  // LOAD MORE
  // ------------------------------------------------------------
  Future<void> loadMore() async {
    if (!hasMore || isLoadingMore || lastDoc == null) return;

    setState(() => isLoadingMore = true);

    Query q = FirebaseFirestore.instance
        .collection("posts")
        .orderBy("timestamp", descending: true)
        .startAfterDocument(lastDoc!)
        .limit(pageSize);

    if (widget.userIdFilter != null) {
      q = FirebaseFirestore.instance
          .collection("posts")
          .where("ownerId", isEqualTo: widget.userIdFilter)
          .orderBy("timestamp", descending: true)
          .startAfterDocument(lastDoc!)
          .limit(pageSize);
    }

    final snap = await q.get();

    posts.addAll(snap.docs);
    lastDoc = snap.docs.isNotEmpty ? snap.docs.last : lastDoc;
    hasMore = snap.docs.length == pageSize;

    runFeedAlgorithm();

    setState(() => isLoadingMore = false);
  }

  // ------------------------------------------------------------
  // FEED-ALGORITHMUS
  // ------------------------------------------------------------
  void runFeedAlgorithm() {
    final r = Random();

    List<DocumentSnapshot> boosted = List.from(posts);
    boosted.shuffle();

    boosted.sort((a, b) {
      final da = a.data() as Map<String, dynamic>;
      final db = b.data() as Map<String, dynamic>;

      double scoreA = computeScore(da, r);
      double scoreB = computeScore(db, r);

      return scoreB.compareTo(scoreA);
    });

    posts = boosted;
  }

  double computeScore(Map<String, dynamic> p, Random r) {
    double score = 0;

    final timestamp = p["timestamp"] as Timestamp?;
    final likes = (p["likes"] ?? 0) as int;
    final type = (p["type"] ?? "image") as String;

    if (timestamp != null) {
      final minsAgo = DateTime.now().difference(timestamp.toDate()).inMinutes;
      score += 200000 / max(minsAgo, 1);
    }

    score += likes * 5;

    if (type == "reel") score += 2000;
    if (type == "auto") score += 800;

    score += r.nextDouble() * 200;

    return score;
  }

  // ------------------------------------------------------------
  // UI
  // ------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    List<DocumentSnapshot> filtered = posts;

    if (widget.searchFilter != null && widget.searchFilter!.isNotEmpty) {
      final q = widget.searchFilter!.toLowerCase();

      filtered =
          posts.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final desc = (data['description'] ?? '').toString().toLowerCase();
            final owner = (data['ownerName'] ?? '').toString().toLowerCase();
            return desc.contains(q) || owner.contains(q);
          }).toList();
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (scroll) {
        if (scroll.metrics.pixels >= scroll.metrics.maxScrollExtent - 150) {
          loadMore();
        }
        return false;
      },
      child: GridView.builder(
        padding: const EdgeInsets.all(4),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final doc = filtered[index];
          final data = doc.data() as Map<String, dynamic>;

          final imageUrl = data["imageUrl"] as String?;
          final type = (data["type"] ?? "image") as String;

          final String? heroTag =
              type == "auto" ? null : doc.id; // keine Hero-Anim für Autos

          return InkWell(
            onTap: () {
              if (type == "auto") {
                // Autos → direkt auf Detail
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => AutoDetailScreen(carId: doc.id, carData: data),
                  ),
                );
              } else {
                // Bilder & Videos → TikTokFeed
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => TikTokFeedScreen(
                          initialPostId: doc.id,
                          ownerFilter: widget.userIdFilter,
                        ),
                  ),
                );
              }
            },
            child: Hero(
              tag: heroTag ?? "no-hero-${doc.id}",
              // wenn heroTag null → trotzdem stabiler Key
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Stack(
                  children: [
                    MediaView(
                      url: imageUrl,
                      type: "image",
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      showControls: false,
                      heroTag: heroTag,
                    ),

                    if (type == "reel" || type == "video")
                      const Positioned(
                        bottom: 4,
                        right: 4,
                        child: Icon(
                          Icons.play_circle_fill,
                          color: Colors.white,
                        ),
                      ),

                    if (type == "auto")
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            "AUTO",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
