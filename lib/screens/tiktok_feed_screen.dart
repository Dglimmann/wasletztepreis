// lib/screens/tiktok_feed_screen.dart

import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/feed_stats_service.dart';
import '../widgets/media_view.dart';
import '../widgets/tiktok_action_buttons.dart';
import '../widgets/image_viewer.dart';
import 'auto_detail_screen.dart';

class TikTokFeedScreen extends StatefulWidget {
  /// optional: der Post, auf dem wir starten sollen
  final String? initialPostId;

  /// optional: Filter für den Feed
  /// "reel" = nur Reels/Videos
  /// "auto" = nur Auto-Posts
  /// "image" = nur Bilder
  final String? filterType;

  /// optional: nur Posts eines bestimmten Users (z.B. Profil-Grid)
  final String? ownerFilter;

  const TikTokFeedScreen({
    super.key,
    this.initialPostId,
    this.filterType,
    this.ownerFilter,
  });

  @override
  State<TikTokFeedScreen> createState() => _TikTokFeedScreenState();
}

class _TikTokFeedScreenState extends State<TikTokFeedScreen> {
  final PageController pageCtrl = PageController();

  bool isInitialLoading = true;
  bool isLoadingMore = false;
  bool hasMore = true;

  final int pageSize = 20;

  List<DocumentSnapshot<Map<String, dynamic>>> items = [];
  DocumentSnapshot<Map<String, dynamic>>? lastDoc;

  Map<String, dynamic> userStats = {};
  bool statsLoaded = false;

  // Watch-Time System
  int currentIndex = 0;
  DateTime? viewStartTime;

  // Fullscreen-Image-Overlay
  bool _isImageOverlayOpen = false;
  List<String> _overlayImages = [];

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  @override
  void dispose() {
    pageCtrl.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------
  // 🔥 INITIAL LOAD
  // ----------------------------------------------------------
  Future<void> _loadFeed() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        userStats = await FeedStatsService.getUserStats(uid);
        statsLoaded = true;
      }

      final postsRef = FirebaseFirestore.instance.collection("posts");

      Query<Map<String, dynamic>> q = postsRef;

      // optional: nur bestimmter User (Profil)
      if (widget.ownerFilter != null) {
        q = q.where("ownerId", isEqualTo: widget.ownerFilter);
      }

      // Typ-Filter
      if (widget.filterType != null) {
        q = q.where("type", isEqualTo: widget.filterType);
      } else {
        q = q.where("type", whereIn: ["reel", "auto", "image"]);
      }

      q = q.orderBy("timestamp", descending: true);

      final snap = await q.limit(pageSize).get();

      items = snap.docs;
      lastDoc = items.isNotEmpty ? items.last : null;
      hasMore = items.length == pageSize;

      _applyFeedRanking();

      if (!mounted) return;

      setState(() {
        isInitialLoading = false;
      });

      if (items.isNotEmpty) {
        int startIndex = 0;

        if (widget.initialPostId != null && widget.initialPostId!.isNotEmpty) {
          final idx = items.indexWhere((d) => d.id == widget.initialPostId);
          if (idx != -1) {
            startIndex = idx;
          }
        }

        currentIndex = startIndex;
        viewStartTime = DateTime.now();

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (pageCtrl.hasClients) {
            pageCtrl.jumpToPage(startIndex);
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isInitialLoading = false;
      });
    }
  }

  // ----------------------------------------------------------
  // 🔥 LOAD MORE (Infinite Scroll)
  // ----------------------------------------------------------
  Future<void> _loadMore() async {
    if (!hasMore || isLoadingMore || lastDoc == null) return;

    setState(() => isLoadingMore = true);

    try {
      final postsRef = FirebaseFirestore.instance.collection("posts");

      Query<Map<String, dynamic>> q = postsRef;

      if (widget.ownerFilter != null) {
        q = q.where("ownerId", isEqualTo: widget.ownerFilter);
      }

      if (widget.filterType != null) {
        q = q.where("type", isEqualTo: widget.filterType);
      } else {
        q = q.where("type", whereIn: ["reel", "auto", "image"]);
      }

      q = q.orderBy("timestamp", descending: true);

      final snap = await q.startAfterDocument(lastDoc!).limit(pageSize).get();

      final newDocs = snap.docs;

      items.addAll(newDocs);
      if (newDocs.isNotEmpty) {
        lastDoc = newDocs.last;
      }
      hasMore = newDocs.length == pageSize;

      _applyFeedRanking();
    } finally {
      if (!mounted) return;
      setState(() => isLoadingMore = false);
    }
  }

  // ----------------------------------------------------------
  // ⭐ HANDLE WATCH START (Page gewechselt)
  // ----------------------------------------------------------
  void _handleViewStart(int newIndex) {
    if (newIndex < 0 || newIndex >= items.length) return;

    final now = DateTime.now();

    if (viewStartTime != null &&
        currentIndex >= 0 &&
        currentIndex < items.length) {
      final durationMs = now.difference(viewStartTime!).inMilliseconds;
      final oldPost = items[currentIndex];
      final oldData = oldPost.data() ?? {};

      _logWatchTime(
        postId: oldPost.id,
        ownerId: (oldData["ownerId"] ?? "") as String,
        type: (oldData["type"] ?? "image") as String,
        brand: oldData["brand"] as String?,
        durationMs: durationMs,
      );
    }

    currentIndex = newIndex;
    viewStartTime = DateTime.now();
  }

  // ----------------------------------------------------------
  // ⭐ SAVE WATCH TIME
  // ----------------------------------------------------------
  Future<void> _logWatchTime({
    required String postId,
    required String ownerId,
    required String type,
    required String? brand,
    required int durationMs,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final bool skipped = durationMs < 800;

    final userStatsData = <String, dynamic>{
      "lastView": FieldValue.serverTimestamp(),
      "watchTimeMs": FieldValue.increment(durationMs),
      "views": FieldValue.increment(1),
      "skips": FieldValue.increment(skipped ? 1 : 0),
      "longViews": FieldValue.increment(
        (!skipped && durationMs > 5000) ? 1 : 0,
      ),
      "type": type,
      if (brand != null) "brand": brand,
      "ownerId": ownerId,
    };

    await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .collection("stats_posts")
        .doc(postId)
        .set(userStatsData, SetOptions(merge: true));

    await FirebaseFirestore.instance.collection("posts").doc(postId).set({
      "watchScore": FieldValue.increment(durationMs / 100.0),
      "skipScore": FieldValue.increment(skipped ? 1 : 0),
      "lastViewGlobal": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ----------------------------------------------------------
  // FEED-ALGORITHMUS
  // ----------------------------------------------------------
  void _applyFeedRanking() {
    if (items.isEmpty) return;

    final r = Random();
    final boosted = List<DocumentSnapshot<Map<String, dynamic>>>.from(items);

    boosted.sort((a, b) {
      final da = a.data() ?? <String, dynamic>{};
      final db = b.data() ?? <String, dynamic>{};

      final scoreA = _score(da, r);
      final scoreB = _score(db, r);

      return scoreB.compareTo(scoreA);
    });

    items = boosted;
  }

  double _score(Map<String, dynamic> p, Random r) {
    double score = 0;

    final timestamp = p["timestamp"] as Timestamp?;
    final likes = (p["likes"] ?? 0) as int;
    final type = (p["type"] ?? "image") as String;
    final brand = (p["brand"] ?? "").toString();

    if (timestamp != null) {
      final minsAgo = DateTime.now().difference(timestamp.toDate()).inMinutes;
      score += 150000 / max(minsAgo, 1);
    }

    score += likes * 8;

    if (type == "reel") score += 3000;
    if (type == "auto") score += 1200;
    if (type == "image") score += 400;

    final watchScoreRaw = p["watchScore"] ?? 0;
    final skipScoreRaw = p["skipScore"] ?? 0;
    final watchScore = (watchScoreRaw is num) ? watchScoreRaw.toDouble() : 0.0;
    final skipScore = (skipScoreRaw is num) ? skipScoreRaw.toDouble() : 0.0;

    score += watchScore;
    score -= skipScore * 500;

    if (statsLoaded) {
      final Map<String, dynamic> brandViews = Map<String, dynamic>.from(
        userStats["brandViews"] ?? {},
      );

      if (brand.isNotEmpty && brandViews.containsKey(brand)) {
        final brandViewsCount = (brandViews[brand] ?? 0) as int;
        score += min(brandViewsCount * 100.0, 1000.0);
      }

      final total = max((userStats["totalViews"] ?? 0) as int, 1);
      final reelViews = (userStats["reelViews"] ?? 0) as int;
      final autoViews = (userStats["autoViews"] ?? 0) as int;

      final reelRatio = reelViews / total;
      final autoRatio = autoViews / total;

      if (type == "reel") score += reelRatio * 2500;
      if (type == "auto") score += autoRatio * 1500;
    }

    score += r.nextDouble() * 200;

    return score;
  }

  int _extractLikes(Map<String, dynamic> data) {
    final raw = data["likes"];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return 0;
  }

  // ----------------------------------------------------------
  // IMAGE OVERLAY HANDLING
  // ----------------------------------------------------------
  void _openImageOverlay(List<String> images) {
    if (images.isEmpty) return;
    setState(() {
      _overlayImages = images;
      _isImageOverlayOpen = true;
    });
  }

  void _closeImageOverlay() {
    setState(() {
      _isImageOverlayOpen = false;
      _overlayImages = [];
    });
  }

  Widget _buildImageOverlay() {
    return GestureDetector(
      onVerticalDragUpdate: (details) {
        if (details.primaryDelta != null && details.primaryDelta! > 16) {
          _closeImageOverlay();
        }
      },
      child: Container(
        color: Colors.black.withOpacity(0.7), // B) halbtransparent
        child: Stack(
          children: [
            Center(
              child: ImageViewer(
                imageUrls: _overlayImages,
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: GestureDetector(
                onTap: _closeImageOverlay,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 26),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // UI
  // ----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    if (isInitialLoading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (items.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            const Center(
              child: Text(
                "Noch keine Videos 👀",
                style: TextStyle(color: Colors.white70, fontSize: 18),
              ),
            ),
            _buildCloseButton(context),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: pageCtrl,
            scrollDirection: Axis.vertical,
            itemCount: items.length,
            onPageChanged: (i) {
              _handleViewStart(i);

              if (i >= items.length - 5) {
                _loadMore();
              }
            },
            itemBuilder: (context, index) {
              final doc = items[index];
              final data = doc.data() ?? <String, dynamic>{};
              final type = (data["type"] ?? "image") as String;

              FeedStatsService.logView(
                postId: doc.id,
                ownerId: (data["ownerId"] ?? "") as String,
                type: type,
                brand: data["brand"] as String?,
              );

              final ownerName = (data["ownerName"] ?? "").toString();
              final description = (data["description"] ?? "").toString().trim();
              final ownerImage = (data["ownerProfileImage"] ?? "").toString();
              final likes = _extractLikes(data);

              Widget content;

              // -----------------------------------
              // VIDEO / REEL
              // -----------------------------------
              if ((type == "reel" || type == "video") &&
                  data["videoUrl"] != null) {
                content = Stack(
                  children: [
                    MediaView(
                      url: data["videoUrl"] as String?,
                      type: "video",
                      autoPlay: true,
                      loop: true,
                      fit: BoxFit.cover,
                      showControls: true,
                      tapToToggleMute: true,
                      startMuted: false,
                      heroTag: doc.id,
                    ),
                    _buildTopGradient(),
                    _buildBottomGradient(),
                    _buildBottomInfo(ownerName, description),
                    TikTokActionButtons(
                      postId: doc.id,
                      ownerId: (data["ownerId"] ?? "") as String,
                      ownerImage: ownerImage.isNotEmpty ? ownerImage : null,
                      initialLikes: likes,
                    ),
                  ],
                );
              }
              // -----------------------------------
              // AUTO POST → klickbar auf Detail
              // -----------------------------------
              else if (type == "auto") {
                final brand = (data["brand"] ?? "").toString();
                final model = (data["model"] ?? "").toString();

                final images = (data["images"] as List?) ?? [];
                final first =
                    images.isNotEmpty ? images.first as String? : null;

                content = GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) =>
                                AutoDetailScreen(carId: doc.id, carData: data),
                      ),
                    );
                  },
                  child: Stack(
                    children: [
                      MediaView(
                        url: first ?? data["imageUrl"] as String?,
                        type: "image",
                        fit: BoxFit.cover,
                      ),
                      _buildTopGradient(),
                      _buildBottomGradient(),
                      Positioned(
                        bottom: 80,
                        left: 16,
                        child: Text(
                          "$brand $model",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            shadows: [
                              Shadow(color: Colors.black, blurRadius: 10),
                            ],
                          ),
                        ),
                      ),
                      _buildBottomInfo(ownerName, description),
                      TikTokActionButtons(
                        postId: doc.id,
                        ownerId: (data["ownerId"] ?? "") as String,
                        ownerImage: ownerImage.isNotEmpty ? ownerImage : null,
                        initialLikes: likes,
                      ),
                    ],
                  ),
                );
              }
              // -----------------------------------
              // IMAGE POST (MIT MULTI-IMAGE SUPPORT)
              // -----------------------------------
              else {
                final List<String> imageUrls = [];

                if (data["images"] is List) {
                  for (final e in (data["images"] as List)) {
                    final s = e?.toString();
                    if (s != null && s.isNotEmpty) imageUrls.add(s);
                  }
                }

                final single = (data["imageUrl"] ?? "").toString();
                if (imageUrls.isEmpty && single.isNotEmpty) {
                  imageUrls.add(single);
                }

                content = Stack(
                  children: [
                    GestureDetector(
                      onTap: () => _openImageOverlay(imageUrls),
                      child: Hero(
                        tag: doc.id,
                        child: ImageViewer(
                          imageUrls: imageUrls,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    _buildTopGradient(),
                    _buildBottomGradient(),
                    _buildBottomInfo(ownerName, description),
                    TikTokActionButtons(
                      postId: doc.id,
                      ownerId: (data["ownerId"] ?? "") as String,
                      ownerImage: ownerImage.isNotEmpty ? ownerImage : null,
                      initialLikes: likes,
                    ),
                  ],
                );
              }

              return content;
            },
          ),

          if (isLoadingMore)
            const Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),

          _buildCloseButton(context),

          // Fullscreen-Image-Overlay (B: halbtransparent)
          if (_isImageOverlayOpen) Positioned.fill(child: _buildImageOverlay()),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // UI HELPERS
  // ----------------------------------------------------------

  Widget _buildCloseButton(BuildContext context) {
    return Positioned(
      top: 40,
      left: 16,
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.35),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back, color: Colors.white, size: 26),
        ),
      ),
    );
  }

  Widget _buildTopGradient() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 120,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black.withOpacity(0.45), Colors.transparent],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomGradient() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 180,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Colors.black.withOpacity(0.45), Colors.transparent],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomInfo(String ownerName, String description) {
    final hasText = ownerName.isNotEmpty || description.isNotEmpty;
    if (!hasText) return const SizedBox.shrink();

    return Positioned(
      left: 16,
      right: 80,
      bottom: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ownerName.isNotEmpty)
            Text(
              "@$ownerName",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                shadows: [Shadow(color: Colors.black, blurRadius: 8)],
              ),
            ),
          if (description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
