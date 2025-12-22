// lib/widgets/image_viewer.dart
import 'dart:typed_data'; // ← FIX für Uint8List
import 'package:flutter/material.dart';

// Transparenter Platzhalter (PNG 1×1)
const List<int> kTransparentImage = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
];

class ImageViewer extends StatefulWidget {
  final List<String> imageUrls;
  final BoxFit fit;
  final double? width;
  final double? height;

  const ImageViewer({
    super.key,
    required this.imageUrls,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<ImageViewer> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrls.isEmpty) {
      return Container(color: Colors.black);
    }

    return Stack(
      children: [
        // -----------------------------------
        // BILDER DURCHSWIPEN
        // -----------------------------------
        PageView.builder(
          controller: _pageController,
          itemCount: widget.imageUrls.length,
          scrollDirection: Axis.horizontal,
          onPageChanged: (i) {
            setState(() => _currentIndex = i);
          },
          itemBuilder: (context, index) {
            final url = widget.imageUrls[index];

            return FadeInImage(
              placeholder: MemoryImage(
                Uint8List.fromList(kTransparentImage),
              ), // FIX
              image: NetworkImage(url),
              fit: widget.fit,
              width: widget.width ?? double.infinity,
              height: widget.height ?? double.infinity,
              placeholderFit: BoxFit.cover,
              imageErrorBuilder: (_, __, ___) {
                return Container(
                  color: Colors.grey.shade900,
                  child: const Center(
                    child: Icon(
                      Icons.broken_image,
                      color: Colors.white54,
                      size: 40,
                    ),
                  ),
                );
              },
            );
          },
        ),

        // -----------------------------------
        // POSITIONIERTER DOT-INDIKATOR
        // -----------------------------------
        if (widget.imageUrls.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35), // FIX
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(widget.imageUrls.length, (i) {
                    final isActive = i == _currentIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: isActive ? 10 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isActive ? Colors.white : Colors.white54,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
