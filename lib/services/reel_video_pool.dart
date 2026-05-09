import 'dart:async';

import 'package:video_player/video_player.dart';

import '../models/feed_reel.dart';

bool reelLooksLikeVideoUrl(String url) {
  final u = url.toLowerCase();
  return u.contains('.mp4') ||
      u.contains('.webm') ||
      u.contains('.mov') ||
      u.contains('.m4v') ||
      u.contains('video');
}

/// Pre-initializes a small window of reel videos (current ±1) so swipes feel
/// instant. Controllers outside the window are disposed after a short debounce.
class ReelVideoPool {
  final Map<String, VideoPlayerController> _byUrl = {};
  Timer? _pruneTimer;

  VideoPlayerController? controllerFor(String rawUrl) {
    final u = rawUrl.trim();
    final c = _byUrl[u];
    if (c != null && c.value.isInitialized) return c;
    return null;
  }

  /// Ensure [index-1 .. index+1] are initialized in parallel; debounce-prune the rest.
  Future<void> warmWindow(List<FeedReel> reels, int index) async {
    if (reels.isEmpty) return;
    final center = index.clamp(0, reels.length - 1);

    final urls = <String>{};
    for (final off in const [-1, 0, 1]) {
      final j = center + off;
      if (j < 0 || j >= reels.length) continue;
      final u = reels[j].dish.mediaUrl.trim();
      if (u.isNotEmpty && reelLooksLikeVideoUrl(u)) urls.add(u);
    }

    await Future.wait(urls.map(_ensure));

    _pruneTimer?.cancel();
    _pruneTimer = Timer(const Duration(milliseconds: 520), () {
      _pruneKeeping(reels, center);
    });
  }

  Future<void> _ensure(String url) async {
    final existing = _byUrl[url];
    if (existing != null) {
      if (existing.value.isInitialized) return;
      try {
        await existing.initialize();
        await existing.setLooping(true);
        await existing.pause();
      } catch (_) {
        await existing.dispose();
        _byUrl.remove(url);
      }
      return;
    }

    final c = VideoPlayerController.networkUrl(
      Uri.parse(url),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _byUrl[url] = c;
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.pause();
    } catch (_) {
      await c.dispose();
      _byUrl.remove(url);
    }
  }

  void _pruneKeeping(List<FeedReel> reels, int center) {
    final keep = <String>{};
    for (final off in const [-1, 0, 1]) {
      final j = center + off;
      if (j < 0 || j >= reels.length) continue;
      final u = reels[j].dish.mediaUrl.trim();
      if (u.isNotEmpty && reelLooksLikeVideoUrl(u)) keep.add(u);
    }

    for (final key in _byUrl.keys.toList()) {
      if (!keep.contains(key)) {
        final old = _byUrl.remove(key);
        old?.dispose();
      }
    }
  }

  void clear() {
    _pruneTimer?.cancel();
    _pruneTimer = null;
    for (final c in _byUrl.values) {
      c.dispose();
    }
    _byUrl.clear();
  }

  void dispose() {
    clear();
  }
}
