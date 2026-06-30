import 'package:cached_video_player_plus/cached_video_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../models/cultural_resource.dart';

class PreloadService {
  static final PreloadService _instance = PreloadService._internal();
  factory PreloadService() => _instance;
  PreloadService._internal();

  final Set<String> _preloadedUrls = {};

  Future<void> preloadResources(List<CulturalResource> resources, {int limit = 10}) async {
    final toPreload = resources.take(limit).toList();

    for (final resource in toPreload) {
      if (resource.mediaUrls.isEmpty) continue;
      
      final url = resource.mediaUrls.first;
      if (_preloadedUrls.contains(url)) continue;
      
      _preloadedUrls.add(url);

      try {
        if (resource.mediaType == MediaType.video) {
          // Pre-cache video using the package's static method
          await CachedVideoPlayerPlus.preCacheVideo(Uri.parse(url));
        } else if (resource.mediaType == MediaType.image) {
          // Pre-cache image
          await DefaultCacheManager().downloadFile(url);
        }
      } catch (e) {
        debugPrint('Failed to preload $url: $e');
      }
    }
  }
}
