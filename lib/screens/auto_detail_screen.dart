// lib/screens/auto_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:share_plus/share_plus.dart';

import '../services/chat_service.dart';
import '../chat/chat_screen.dart';
import '../widgets/media_view.dart';
import '../services/save_service.dart';
import '../widgets/app_snackbar.dart';

class AutoDetailScreen extends StatefulWidget {
  final String carId;
  final Map<String, dynamic> carData;

  const AutoDetailScreen({
    super.key,
    required this.carId,
    required this.carData,
  });

  @override
  State<AutoDetailScreen> createState() => _AutoDetailScreenState();
}

class _AutoDetailScreenState extends State<AutoDetailScreen> {
  int _currentPage = 0;

  bool isFavorite = false;
  bool favLoading = true;

  /// 🔊 Video-Mute-Status (nur UI-Icon aktuell)
  bool _videoMuted = false;

  @override
  void initState() {
    super.initState();
    _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    final fav = await SaveService.isSaved("car", widget.carId);
    if (mounted) {
      setState(() {
        isFavorite = fav;
        favLoading = false;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    if (favLoading) return;

    setState(() => favLoading = true);

    if (isFavorite) {
      await SaveService.remove("car", widget.carId);
      if (mounted) {
        showAppSnack(context, "Aus Gespeichert entfernt");
      }
    } else {
      await SaveService.save("car", widget.carId);
      if (mounted) {
        showAppSnack(context, "Auto gespeichert ✅");
      }
    }

    if (mounted) {
      setState(() {
        isFavorite = !isFavorite;
        favLoading = false;
      });
    }
  }

  // Safe int parser
  int parseInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString().replaceAll(".0", "")) ?? 0;
  }

  // 🔗 Teilen
  void _shareCar() {
    final data = widget.carData;

    final String title = (data['title'] ?? 'Fahrzeug').toString();
    final double price = (data['price'] ?? 0).toDouble();
    final String location = (data['location'] ?? 'Unbekannt').toString();

    // optional: falls du später z.B. einen Deeplink oder Weblink speicherst
    final String? shareUrl = data['shareUrl'] as String?;

    final buffer =
        StringBuffer()
          ..writeln('Schau dir dieses Auto an:')
          ..writeln(title)
          ..writeln('${price.toStringAsFixed(0)} € in $location');

    if (shareUrl != null && shareUrl.isNotEmpty) {
      buffer.writeln();
      buffer.writeln(shareUrl);
    }

    Share.share(buffer.toString());
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.carData;

    final String title = (data['title'] ?? 'Fahrzeug').toString();
    final double price = (data['price'] ?? 0).toDouble();
    final String location = (data['location'] ?? 'Unbekannt').toString();
    final String brand = (data['brand'] ?? '').toString();
    final String model = (data['model'] ?? '').toString();

    final int kilometers = parseInt(data['kilometers']);
    final int power = parseInt(data['power']);
    final int year = parseInt(data['year']);

    final String fuelType = (data['fuelType'] ?? '').toString();
    final String transmission = (data['transmission'] ?? '').toString();
    final String bodyType = (data['bodyType'] ?? '').toString();
    final String tuvUntil = (data['tuvUntil'] ?? '').toString();
    final bool unfallfrei = (data['unfallfrei'] ?? false) == true;
    final String description = (data['description'] ?? '').toString();
    final String ownerId = (data['ownerId'] ?? '').toString();

    final List images = (data['images'] as List?) ?? const <dynamic>[];
    final String? videoUrl = data['videoUrl'] as String?;

    /// 🔁 Medienliste aus Bildern + optionalem Video
    final List<Map<String, String>> mediaItems = [
      ...images.whereType<String>().map((u) => {'type': 'image', 'url': u}),
      if (videoUrl != null && videoUrl.isNotEmpty)
        {'type': 'video', 'url': videoUrl},
    ];

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        elevation: 0.5,
        actions: [
          // SHARE
          IconButton(
            tooltip: 'Teilen',
            onPressed: _shareCar,
            icon: const Icon(Icons.ios_share_outlined),
          ),
          // FAVORITE
          IconButton(
            onPressed: favLoading ? null : _toggleFavorite,
            icon:
                favLoading
                    ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.red : Colors.black,
                    ),
          ),
        ],
      ),

      // Bottom bar: Preis + Kontakt
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              // Preis + km
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${price.toStringAsFixed(0)} €',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (kilometers > 0)
                    Text(
                      '$kilometers km',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),

              // Haupt-Call-to-Action: Chat
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      (currentUserId == null || ownerId.isEmpty)
                          ? null
                          : () {
                            ChatHelper.openOrCreateChat(
                              currentUserId,
                              ownerId,
                            ).then((chatId) {
                              if (!mounted) return;
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => ChatScreen(
                                        chatId: chatId,
                                        currentUserId: currentUserId,
                                        otherUserId: ownerId,
                                      ),
                                ),
                              );
                            });
                          },
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Verkäufer kontaktieren'),
                ),
              ),
              const SizedBox(width: 8),

              // Schneller Save-Button (zusätzlich zum AppBar-Herz)
              IconButton(
                tooltip: isFavorite ? 'Aus Favoriten entfernen' : 'Merken',
                onPressed: favLoading ? null : _toggleFavorite,
                icon: Icon(isFavorite ? Icons.bookmark : Icons.bookmark_border),
              ),
            ],
          ),
        ),
      ),

      // CONTENT
      body: ListView(
        children: [
          // -----------------------------------
          // MEDIA-CAROUSEL (mit Video-Mute-Icon)
          // -----------------------------------
          if (mediaItems.isNotEmpty)
            Column(
              children: [
                SizedBox(
                  height: 270,
                  child: PageView.builder(
                    itemCount: mediaItems.length,
                    onPageChanged: (i) => setState(() => _currentPage = i),
                    itemBuilder: (context, index) {
                      final item = mediaItems[index];
                      final isVideo = item['type'] == 'video';

                      return Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            children: [
                              // Video/Image
                              Positioned.fill(
                                child: GestureDetector(
                                  onTap: () {
                                    if (!isVideo) return;
                                    setState(() {
                                      _videoMuted = !_videoMuted;
                                    });
                                    // ⚠️ aktuell nur Icon-Status,
                                    // echte Lautstärke-Steuerung könnten wir
                                    // später direkt in MediaView einbauen.
                                  },
                                  child: MediaView(
                                    url: item['url']!,
                                    type: item['type']!,
                                    fit: BoxFit.cover,
                                    autoPlay: isVideo,
                                    loop: true,
                                  ),
                                ),
                              ),

                              // kleine schwarze Bubble für Lautstärke-Icon
                              if (isVideo)
                                Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.45),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Icon(
                                      _videoMuted
                                          ? Icons.volume_off
                                          : Icons.volume_up,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Small indicators
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    mediaItems.length,
                    (idx) => Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            idx == _currentPage
                                ? Colors.black
                                : Colors.grey.shade400,
                      ),
                    ),
                  ),
                ),
              ],
            ),

          // -----------------------------------
          // HEADER: Titel + Basisinfos
          // -----------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
          ),

          if (brand.isNotEmpty || model.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "$brand $model",
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    location,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 4),

          // -----------------------------------
          // TECHNISCHE DATEN – CARD
          // -----------------------------------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Fahrzeugdaten",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (year > 0) _chip(Icons.calendar_today, "$year"),
                        if (kilometers > 0)
                          _chip(Icons.speed, "$kilometers km"),
                        if (power > 0) _chip(Icons.flash_on, "$power PS"),
                        if (fuelType.isNotEmpty)
                          _chip(Icons.local_gas_station, fuelType),
                        if (transmission.isNotEmpty)
                          _chip(Icons.settings, transmission),
                        if (bodyType.isNotEmpty)
                          _chip(Icons.directions_car_filled, bodyType),
                        if (tuvUntil.isNotEmpty)
                          _chip(Icons.verified, "TÜV bis $tuvUntil"),
                        _chip(
                          Icons.security,
                          unfallfrei ? "Unfallfrei" : "Unfall gehabt",
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // -----------------------------------
          // BESCHREIBUNG – CARD
          // -----------------------------------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Beschreibung",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description.isEmpty
                          ? "Keine Beschreibung vorhanden."
                          : description,
                      style: const TextStyle(fontSize: 14, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label) {
    return Chip(
      avatar: Icon(icon, size: 16, color: Colors.black87),
      label: Text(label),
      backgroundColor: Colors.grey.shade200,
    );
  }
}
