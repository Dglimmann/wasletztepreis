import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'home_screen.dart';
import 'explore_screen.dart';
import 'chat_list_screen.dart';
import 'profile_screen.dart';

import 'upload_post_screen.dart';
import 'upload_story_screen.dart';
import 'upload_auto_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  String get currentUserId => FirebaseAuth.instance.currentUser!.uid;

  late final List<Widget> _screens = [
    const HomeScreen(),
    const ExploreScreen(),
    const SizedBox(), // Dummy für "+"
    ChatListScreen(currentUserId: currentUserId),
    ProfileScreen(viewedUserId: currentUserId),
  ];

  void _onItemTapped(int index) {
    if (index == 2) {
      _openUploadSheet(); // ✅ HIER kommt jetzt das Slide-Up Menü
      return;
    }

    setState(() => _selectedIndex = index);
  }

  // ✅ MODERNES UPLOAD BOTTOM SHEET
  void _openUploadSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Bar
              Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),

              const Text(
                "Was möchtest du hochladen?",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 24),

              _uploadTile(
                icon: Icons.image,
                text: "Beitrag",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const UploadPostScreen()),
                  );
                },
              ),

              _uploadTile(
                icon: Icons.auto_stories,
                text: "Story",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const UploadStoryScreen(),
                    ),
                  );
                },
              ),

              _uploadTile(
                icon: Icons.directions_car,
                text: "Fahrzeug verkaufen",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const UploadAutoScreen()),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _uploadTile({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 26),
                const SizedBox(width: 14),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.arrow_forward_ios, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],

      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildTab(Icons.home, 0, "Home"),
              _buildTab(Icons.explore, 1, "Explore"),
              _buildTab(Icons.add_box, 2, "Upload"), // ✅ Wird jetzt Sheet
              _buildTab(Icons.chat_bubble, 3, "Chat"),
              _buildTab(Icons.person, 4, "Profil"),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(IconData icon, int index, String label) {
    final isSelected = index == _selectedIndex;

    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: isSelected ? Colors.blue : Colors.grey, size: 26),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isSelected ? Colors.blue : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
