import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_video_player_plus/cached_video_player_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../../models/cultural_resource.dart';

class MediaItem {
  const MediaItem({required this.url, required this.type});
  final String url;
  final MediaType type;
}

// ─── Media Gallery (swipeable) ────────────────────────────────────────────────
class MediaGallery extends StatefulWidget {
  const MediaGallery({super.key, required this.items});
  final List<MediaItem> items;

  @override
  State<MediaGallery> createState() => _MediaGalleryState();
}

class _MediaGalleryState extends State<MediaGallery> {
  final _pageController = PageController();
  int _currentIndex = 0;
  late List<double> _aspectRatios;

  @override
  void initState() {
    super.initState();
    _aspectRatios = widget.items.map((item) {
      if (item.type == MediaType.video) {
        return 16 / 9; // Default to horizontal video, will update on load
      }
      return 4 / 5; // Default for images (1080x1350)
    }).toList();
  }

  void _onAspectRatioReady(int index, double ratio) {
    if (!mounted) return;
    if ((_aspectRatios[index] - ratio).abs() > 0.01) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _aspectRatios[index] = ratio;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Center(child: Icon(Icons.auto_stories, size: 64, color: Colors.grey)),
      );
    }

    return AspectRatio(
      aspectRatio: _aspectRatios[_currentIndex],
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.items.length,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            itemBuilder: (context, i) => MediaViewer(
              item: widget.items[i],
              onAspectRatioReady: (ratio) => _onAspectRatioReady(i, ratio),
            ),
          ),
        // Page indicator dots
        if (widget.items.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.items.length, (i) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentIndex == i ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _currentIndex == i ? Colors.white : Colors.white54,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
        // Media count badge
        if (widget.items.length > 1)
          Positioned(
            top: 12,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_currentIndex + 1} / ${widget.items.length}',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
      ],
    ),
  );
}
}

// ─── Single Media Viewer ──────────────────────────────────────────────────────
class MediaViewer extends StatefulWidget {
  const MediaViewer({super.key, required this.item, this.onAspectRatioReady});
  final MediaItem item;
  final ValueChanged<double>? onAspectRatioReady;

  @override
  State<MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<MediaViewer> {
  CachedVideoPlayerPlus? _cachedPlayer;
  VideoPlayerController? _videoController;
  AudioPlayer? _audioPlayer;
  bool _isVideoInitialized = false;
  bool _isPlaying = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    if (widget.item.type == MediaType.video) {
      try {
        final uri = Uri.tryParse(widget.item.url);
        if (uri != null && uri.hasScheme) {
          _cachedPlayer = CachedVideoPlayerPlus.networkUrl(uri);
          _cachedPlayer!.initialize().then((_) {
            if (mounted) {
              _videoController = _cachedPlayer!.controller;
              setState(() => _isVideoInitialized = true);
              if (widget.onAspectRatioReady != null) {
                widget.onAspectRatioReady!(_videoController!.value.aspectRatio);
              }
              _videoController!.addListener(() {
                if (mounted) setState(() => _isPlaying = _videoController!.value.isPlaying);
              });
            }
          }).catchError((error) {
            // Handle video initialization error
            if (mounted) setState(() => _isVideoInitialized = false);
          });
        } else {
          if (mounted) setState(() => _isVideoInitialized = false);
        }
      } catch (e) {
        // Handle URL parsing error
        if (mounted) setState(() => _isVideoInitialized = false);
      }
    } else if (widget.item.type == MediaType.audio) {
      try {
        _audioPlayer = AudioPlayer();
        _audioPlayer!.onPlayerStateChanged.listen((state) {
          if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
        });
      } catch (e) {
        // Handle audio player initialization error
      }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _audioPlayer?.dispose();
    _cachedPlayer?.dispose();
    super.dispose();
  }

  void _toggleVideoPlay() {
    if (_videoController == null) return;
    if (_videoController!.value.isPlaying) {
      _videoController!.pause();
    } else {
      _videoController!.play();
    }
  }

  void _toggleMute() {
    if (_videoController == null) return;
    setState(() {
      _isMuted = !_isMuted;
      _videoController!.setVolume(_isMuted ? 0 : 1.0);
    });
  }

  void _toggleAudio() async {
    if (_audioPlayer == null) return;
    try {
      if (_isPlaying) {
        await _audioPlayer!.pause();
      } else {
        final uri = Uri.tryParse(widget.item.url);
        if (uri != null && uri.hasScheme) {
          await _audioPlayer!.play(UrlSource(widget.item.url));
        }
      }
    } catch (e) {
      // Handle audio playback error
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    switch (widget.item.type) {
      // Image
      case MediaType.image:
      case MediaType.mixed:
        return GestureDetector(
          onTap: () => _showFullscreenImage(context, widget.item.url),
          child: CachedNetworkImage(
            imageUrl: widget.item.url,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(
              color: theme.colorScheme.surfaceContainerHighest,
              child: const Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (_, __, ___) => Container(
              color: theme.colorScheme.surfaceContainerHighest,
              child: const Center(child: Icon(Icons.broken_image, size: 64, color: Colors.grey)),
            ),
          ),
        );

      // Video
      case MediaType.video:
        if (!_isVideoInitialized || _videoController == null) {
          return Container(
            color: Colors.black,
            child: const Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }
        return Stack(
          alignment: Alignment.center,
          children: [
            GestureDetector(
              onTap: _toggleVideoPlay,
              child: SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _videoController!.value.size.width,
                    height: _videoController!.value.size.height,
                    child: VideoPlayer(_videoController!),
                  ),
                ),
              ),
            ),
            if (!_isPlaying)
              GestureDetector(
                onTap: _toggleVideoPlay,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Colors.black45,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.play_arrow, color: Colors.white, size: 48),
                ),
              ),
            // Mute Button
            Positioned(
              bottom: 24,
              right: 16,
              child: IconButton(
                icon: Icon(_isMuted ? Icons.volume_off : Icons.volume_up, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.black45),
                onPressed: _toggleMute,
              ),
            ),
            // Progress bar at the bottom
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: VideoProgressIndicator(
                _videoController!,
                allowScrubbing: true,
                colors: VideoProgressColors(
                  playedColor: theme.colorScheme.primary,
                  bufferedColor: Colors.white30,
                  backgroundColor: Colors.white12,
                ),
              ),
            ),
          ],
        );

      // Audio
      case MediaType.audio:
        return Container(
          color: theme.colorScheme.surfaceContainerHighest,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.audiotrack, size: 80, color: theme.colorScheme.primary),
              const SizedBox(height: 20),
              Text('Audio Recording', style: theme.textTheme.titleMedium),
              const SizedBox(height: 20),
              IconButton.filled(
                iconSize: 48,
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: const EdgeInsets.all(16),
                ),
                onPressed: _toggleAudio,
                icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
              ),
            ],
          ),
        );

      // Document / PDF
      case MediaType.document:
        return Container(
          color: theme.colorScheme.surfaceContainerHighest,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.picture_as_pdf, size: 80, color: theme.colorScheme.error),
              const SizedBox(height: 20),
              Text('Document File', style: theme.textTheme.titleMedium),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () async {
                  final uri = Uri.tryParse(widget.item.url);
                  if (uri != null && uri.hasScheme) {
                    try {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    } catch (e) {
                      // Handle launch error
                    }
                  }
                },
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open Document'),
              ),
            ],
          ),
        );
    }
  }

  void _showFullscreenImage(BuildContext context, String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullscreenImageView(url: url),
      ),
    );
  }
}

// ─── Fullscreen Image Viewer ──────────────────────────────────────────────────
class FullscreenImageView extends StatelessWidget {
  const FullscreenImageView({super.key, required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () => Share.share(url),
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          scaleEnabled: true,
          minScale: 0.5,
          maxScale: 4.0,
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            placeholder: (_, __) => const CircularProgressIndicator(color: Colors.white),
            errorWidget: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white, size: 64),
          ),
        ),
      ),
    );
  }
}
