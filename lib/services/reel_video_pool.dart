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

/// Pre-initializes reel videos around the current index for faster playback.
class ReelVideoPool {
  final Map<String, VideoPlayerController> _byUrl = {};
  final Map<String, Future<void>> _initFutures = {};
  Timer? _pruneTimer;

  static const _windowOffsets = [-2, -1, 0, 1, 2];

  VideoPlayerController? controllerFor(String rawUrl) {
    final u = rawUrl.trim();
    return _byUrl[u];
  }

  bool isReady(String rawUrl) {
    final c = controllerFor(rawUrl);
    return c != null && c.value.isInitialized;
  }

  /// Preload the first reel before showing the feed UI.
  Future<void> warmFirst(List<FeedReel> reels) async {
    if (reels.isEmpty) return;
    final url = reels.first.dish.mediaUrl.trim();
    if (url.isEmpty || !reelLooksLikeVideoUrl(url)) return;
    await _ensure(url);
  }

  Future<void> warmWindow(List<FeedReel> reels, int index) async {
    if (reels.isEmpty) return;
    final center = index.clamp(0, reels.length - 1);

    final urls = <String>{};
    for (final off in _windowOffsets) {
      final j = center + off;
      if (j < 0 || j >= reels.length) continue;
      final u = reels[j].dish.mediaUrl.trim();
      if (u.isNotEmpty && reelLooksLikeVideoUrl(u)) urls.add(u);
    }

    // Initialize current video first, then neighbors in parallel.
    final ordered = <String>[];
    final centerUrl = reels[center].dish.mediaUrl.trim();
    if (urls.contains(centerUrl)) {
      ordered.add(centerUrl);
    }
    ordered.addAll(urls.where((u) => u != centerUrl));

    if (ordered.isEmpty) return;
    await _ensure(ordered.first);
    if (ordered.length > 1) {
      await Future.wait(ordered.skip(1).map(_ensure));
    }

    _pruneTimer?.cancel();
    _pruneTimer = Timer(const Duration(milliseconds: 400), () {
      _pruneKeeping(reels, center);
    });
  }

  Future<void> _ensure(String url) {
    final existing = _initFutures[url];
    if (existing != null) return existing;

    final future = _initController(url);
    _initFutures[url] = future;
    return future.whenComplete(() => _initFutures.remove(url));
  }

  Future<void> _initController(String url) async {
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
    for (final off in _windowOffsets) {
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
    _initFutures.clear();
    for (final c in _byUrl.values) {
      c.dispose();
    }
    _byUrl.clear();
  }

  void dispose() {
    clear();
  }
}
