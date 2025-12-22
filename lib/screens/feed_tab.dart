// lib/screens/feed_tab.dart
import 'package:flutter/material.dart';

import '../widgets/post_grid.dart';

class FeedTab extends StatelessWidget {
  final String searchText;

  const FeedTab({super.key, required this.searchText});

  @override
  Widget build(BuildContext context) {
    return PostsGrid(searchFilter: searchText);
  }
}
