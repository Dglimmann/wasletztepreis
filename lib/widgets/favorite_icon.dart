import 'package:flutter/material.dart';
import '../services/save_service.dart';

class FavoriteIcon extends StatefulWidget {
  final String carId;

  const FavoriteIcon({super.key, required this.carId});

  @override
  State<FavoriteIcon> createState() => _FavoriteIconState();
}

class _FavoriteIconState extends State<FavoriteIcon> {
  bool _isSaved = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final saved = await SaveService.isSaved("car", widget.carId);
    if (mounted) {
      setState(() {
        _isSaved = saved;
        _loading = false;
      });
    }
  }

  Future<void> _toggle() async {
    setState(() => _isSaved = !_isSaved); // Optimistic UI

    if (_isSaved) {
      await SaveService.save("car", widget.carId);
    } else {
      await SaveService.remove("car", widget.carId);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 1),
      );
    }

    return GestureDetector(
      onTap: _toggle,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder:
            (child, anim) => ScaleTransition(scale: anim, child: child),
        child: Icon(
          _isSaved ? Icons.bookmark : Icons.bookmark_border,
          key: ValueKey(_isSaved),
          color: _isSaved ? Colors.deepPurple : Colors.white,
          size: 28,
        ),
      ),
    );
  }
}
