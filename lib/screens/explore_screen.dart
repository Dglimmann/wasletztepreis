// lib/screens/explore_screen.dart
import 'package:flutter/material.dart';

import 'feed_tab.dart';
import 'market_tab.dart';
import 'tiktok_feed_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String searchText = '';
  int currentTab = 0; // 0 = Feed, 1 = Markt

  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => searchText = _searchCtrl.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // --------------------------------------
        // Suchleiste
        // --------------------------------------
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: "Suchen...",
              prefixIcon: const Icon(Icons.search),

              // Video-Bibliothek Button → öffnet kompletten Reel-Feed
              suffixIcon: IconButton(
                icon: const Icon(Icons.video_collection_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => const TikTokFeedScreen(filterType: "reel"),
                    ),
                  );
                },
              ),

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ),

        // --------------------------------------
        // Tab Switcher (Feed / Markt)
        // --------------------------------------
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Container(
            height: 42,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [_tabButton("Feed", 0), _tabButton("Markt", 1)],
            ),
          ),
        ),

        // --------------------------------------
        // Inhalt
        // --------------------------------------
        Expanded(
          child:
              currentTab == 0
                  ? FeedTab(searchText: searchText)
                  : MarketTab(searchText: searchText),
        ),
      ],
    );
  }

  Widget _tabButton(String label, int index) {
    final bool selected = currentTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => currentTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            boxShadow:
                selected
                    ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ]
                    : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected ? Colors.black : Colors.grey[700],
            ),
          ),
        ),
      ),
    );
  }
}
