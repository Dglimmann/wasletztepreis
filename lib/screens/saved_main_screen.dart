import 'package:flutter/material.dart';
import 'saved_cars_screen.dart';

class SavedMainScreen extends StatelessWidget {
  const SavedMainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Gespeichert"),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.directions_car), text: "Autos"),
              Tab(icon: Icon(Icons.grid_on), text: "Beiträge"),
              Tab(icon: Icon(Icons.play_circle), text: "Reels"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            // ✅ funktioniert bereits
            SavedCarsScreen(),

            // 🚧 kommt später
            Center(child: Text("Beiträge gespeichert – kommt bald 👀")),

            // 🚧 kommt später
            Center(child: Text("Reels gespeichert – kommt bald 🎬")),
          ],
        ),
      ),
    );
  }
}
