// lib/widgets/media_view.dart
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class MediaView extends StatefulWidget {
  final String? url;

  /// "image" oder "video"
  final String type;

  final double? width;
  final double? height;
  final BoxFit? fit;

  /// Zeigt Play-/Volume-Overlay
  final bool showControls;

  /// Bild-Zoom im Fullscreen (aktuell ungenutzt in deinem Flow)
  final bool allowZoom;

  /// Auto-Start für Videos
  final bool autoPlay;

  /// Loop für Videos
  final bool loop;

  /// Optionaler Hero-Tag für Animationen
  final String? heroTag;

  /// Wenn true: Tap toggelt Mute/Unmute statt Play/Pause
  final bool tapToToggleMute;

  /// Startet Video stumm?
  final bool startMuted;

  const MediaView({
    super.key,
    required this.url,
    this.type = "image",
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.showControls = true,
    this.allowZoom = false,
    this.autoPlay = false,
    this.loop = false,
    this.heroTag,
    this.tapToToggleMute = false,
    this.startMuted = false,
  });

  @override
  State<MediaView> createState() => _MediaViewState();
}

class _MediaViewState extends State<MediaView> {
  VideoPlayerController? _controller;
  bool _isInit = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();

    if (widget.type == "video" && widget.url != null) {
      _controller = VideoPlayerController.network(widget.url!)
        ..initialize().then((_) {
          if (!mounted) return;
          _controller!.setLooping(widget.loop);
          _controller!.setVolume(widget.startMuted ? 0.0 : 1.0);

          if (widget.autoPlay) {
            _controller!.play();
          }

          setState(() {
            _isInit = true;
            _isMuted = widget.startMuted;
          });
        });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------
  // OPTIONAL: FULLSCREEN-ZOOM VIEW FOR IMAGES
  // ----------------------------------------------------------

  void _openZoomView() {
    if (!widget.allowZoom || widget.url == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => Scaffold(
              backgroundColor: Colors.black,
              body: Stack(
                children: [
                  Center(
                    child: InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 4,
                      child: Hero(
                        tag: widget.heroTag ?? widget.url!,
                        child: Image.network(widget.url!, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 40,
                    left: 20,
                    child: IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 32,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            ),
      ),
    );
  }

  // ----------------------------------------------------------
  // BUILD
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final media = widget.type == "video" ? _buildVideo() : _buildImage();

    if (widget.heroTag != null) {
      return Hero(tag: widget.heroTag!, child: media);
    }

    return media;
  }

  // ----------------------------------------------------------
  // IMAGE VIEW
  // ----------------------------------------------------------

  Widget _buildImage() {
    if (widget.url == null) {
      return Container(
        color: Colors.grey.shade300,
        width: widget.width,
        height: widget.height,
      );
    }

    return GestureDetector(
      onTap: _openZoomView,
      child: Image.network(
        widget.url!,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        errorBuilder: (_, __, ___) {
          return Container(
            color: Colors.grey.shade400,
            child: const Center(child: Icon(Icons.broken_image, size: 40)),
          );
        },
      ),
    );
  }

  // ----------------------------------------------------------
  // VIDEO VIEW
  // ----------------------------------------------------------

  Widget _buildVideo() {
    if (_controller == null || !_isInit) {
      return Container(
        width: widget.width,
        height: widget.height,
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return Stack(
      children: [
        SizedBox(
          width: widget.width,
          height: widget.height,
          child: FittedBox(
            fit: widget.fit ?? BoxFit.cover,
            child: SizedBox(
              width: _controller!.value.size.width,
              height: _controller!.value.size.height,
              child: VideoPlayer(_controller!),
            ),
          ),
        ),

        if (widget.showControls)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                if (widget.tapToToggleMute) {
                  final newMuted = !_isMuted;
                  _controller!.setVolume(newMuted ? 0.0 : 1.0);
                  setState(() => _isMuted = newMuted);
                } else {
                  if (_controller!.value.isPlaying) {
                    _controller!.pause();
                  } else {
                    _controller!.play();
                  }
                  setState(() {});
                }
              },
              child: Stack(
                children: [
                  // Großes Play-Icon nur, wenn wir per Tap Play/Pause steuern
                  if (!widget.tapToToggleMute)
                    AnimatedOpacity(
                      opacity: _controller!.value.isPlaying ? 0.0 : 1.0,
                      duration: const Duration(milliseconds: 200),
                      child: const Center(
                        child: Icon(
                          Icons.play_circle_fill,
                          color: Colors.white,
                          size: 64,
                        ),
                      ),
                    ),

                  // Lautsprecher-Icon oben rechts, wenn wir Mute/Unmute-Modus haben
                  if (widget.tapToToggleMute)
                    Positioned(
                      top: 16,
                      right: 16,
                      child: Icon(
                        _isMuted ? Icons.volume_off : Icons.volume_up,
                        color: Colors.white.withOpacity(0.9),
                        size: 26,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
