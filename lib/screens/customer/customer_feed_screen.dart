import 'dart:async';

import 'package:app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';

import '../../bloc/cart_cubit.dart';
import '../../bloc/cart_state.dart';
import '../../models/feed_reel.dart';
import '../../widgets/restaurant_rating_badge.dart';
import '../../widgets/munch_ui.dart';
import '../../widgets/dish_promo_badges.dart';
import '../../services/customer_feed_service.dart';
import '../../services/reel_video_pool.dart';

class DiscoveryFeedScreen extends StatefulWidget {
  const DiscoveryFeedScreen({super.key});

  @override
  State<DiscoveryFeedScreen> createState() => _DiscoveryFeedScreenState();
}

class _DiscoveryFeedScreenState extends State<DiscoveryFeedScreen> {
  final PageController _pageController = PageController();
  final ReelVideoPool _videoPool = ReelVideoPool();
  int _currentIndex = 0;
  bool _isMuted = false;
  bool _isLiked = false;

  List<FeedReel> _reels = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  Future<void> _loadFeed() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    _videoPool.clear();
    try {
      final list = await CustomerFeedService.instance.fetchFeed(limit: 60);
      if (!mounted) return;
      setState(() {
        _reels = list;
        _loading = false;
        if (list.isEmpty) {
          _currentIndex = 0;
        } else {
          _currentIndex = _currentIndex.clamp(0, list.length - 1);
        }
      });
      if (list.isNotEmpty) {
        unawaited(
          _videoPool.warmFirst(list).then((_) async {
            if (!mounted) return;
            setState(() {});
            await _videoPool.warmWindow(list, _currentIndex);
            if (mounted) setState(() {});
          }),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _onFeedPageChanged(int i) {
    setState(() {
      _currentIndex = i;
      _isLiked = false;
    });
    if (_reels.isNotEmpty) {
      _videoPool.warmWindow(_reels, i).then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _videoPool.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          title: Text('Feed', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
        ),
        body: MunchEmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'Could not load feed',
          subtitle: _error!.length > 120 ? '${_error!.substring(0, 120)}…' : _error,
          action: GradientButton(
            label: 'Retry',
            icon: Icons.refresh_rounded,
            width: 200,
            onTap: _loadFeed,
          ),
        ),
      );
    }

    if (_reels.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: _buildAppBar(solid: true),
        body: MunchEmptyState(
          icon: Icons.restaurant_menu_outlined,
          title: 'No dishes in the feed yet',
          subtitle:
              'When restaurant owners add dishes with video, they appear here for customers.',
          action: GradientButton(
            label: 'Refresh',
            icon: Icons.refresh_rounded,
            width: 200,
            onTap: _loadFeed,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            allowImplicitScrolling: true,
            onPageChanged: _onFeedPageChanged,
            itemCount: _reels.length,
            itemBuilder: (ctx, i) {
              final reel = _reels[i];
              return _DishVideoCard(
                key: ValueKey<String>('reel-${reel.dish.id}'),
                reel: reel,
                isActive: i == _currentIndex,
                isMuted: _isMuted,
                pooledVideo: _videoPool.controllerFor(reel.dish.mediaUrl),
              );
            },
          ),
          Positioned(
            right: 12,
            bottom: 120,
            child: _ActionRail(
              isMuted: _isMuted,
              isLiked: _isLiked,
              onMute: () => setState(() => _isMuted = !_isMuted),
              onLike: () => setState(() => _isLiked = !_isLiked),
              onShare: () {},
              reel: _reels[_currentIndex],
            ),
          ),
          Positioned(
            right: 6,
            top: MediaQuery.of(context).size.height * 0.45,
            child: _ScrollDots(
              count: _reels.length,
              current: _currentIndex,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartAction(BuildContext context) {
    return BlocBuilder<CartCubit, CartState>(
      builder: (context, cart) {
        final n = cart.totalQuantity;
        return _FeedGlassIconButton(
          icon: Icons.shopping_bag_outlined,
          onTap: () => Navigator.pushNamed(context, '/customer/cart'),
          badge: n > 0 ? (n > 99 ? '99+' : '$n') : null,
        );
      },
    );
  }

  AppBar _buildAppBar({bool solid = false}) {
    return AppBar(
      backgroundColor: solid ? AppColors.bg : Colors.transparent,
      elevation: 0,
      title: Row(
        children: [
          Text(
            'For You',
            style: GoogleFonts.bebasNeue(
              fontSize: 22,
              color: Colors.white,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
      actions: [
        _FeedGlassIconButton(
          icon: Icons.refresh_rounded,
          onTap: _loadFeed,
        ),
        _cartAction(context),
        _FeedGlassIconButton(
          icon: Icons.search_rounded,
          onTap: () => Navigator.pushNamed(context, '/customer/search'),
          margin: const EdgeInsets.only(right: 12),
        ),
      ],
    );
  }
}

/// Frosted circular control for feed top bar and side rail.
class _FeedGlassIconButton extends StatelessWidget {
  const _FeedGlassIconButton({
    required this.icon,
    required this.onTap,
    this.badge,
    this.margin,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? badge;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin ?? const EdgeInsets.only(right: 4),
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            if (badge != null)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      badge!,
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

List<String> _chipLabels(FeedReel reel) {
  final out = <String>[];
  final c = reel.dish.cuisine?.trim();
  if (c != null && c.isNotEmpty) out.add(c);
  for (final f in reel.dish.dietaryFlags) {
    final t = f.toString().trim();
    if (t.isNotEmpty) out.add(t);
  }
  if (out.isEmpty && (reel.dish.description?.trim().isNotEmpty ?? false)) {
    final words = reel.dish.description!.trim().split(RegExp(r'\s+')).take(3).join(' ');
    if (words.isNotEmpty) out.add(words);
  }
  return out.take(5).toList();
}

Color _accentFromDishId(String id) {
  var h = 0;
  for (final c in id.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return Color.fromARGB(
    255,
    24 + (h % 80),
    14 + ((h >> 8) % 60),
    8 + ((h >> 16) % 40),
  );
}

class _DishVideoCard extends StatefulWidget {
  final FeedReel reel;
  final bool isActive;
  final bool isMuted;
  final VideoPlayerController? pooledVideo;

  const _DishVideoCard({
    super.key,
    required this.reel,
    required this.isActive,
    required this.isMuted,
    this.pooledVideo,
  });

  @override
  State<_DishVideoCard> createState() => _DishVideoCardState();
}

class _DishVideoCardState extends State<_DishVideoCard> with SingleTickerProviderStateMixin {
  late AnimationController _addedController;
  bool _showAdded = false;
  bool _doubleTapLike = false;

  @override
  void initState() {
    super.initState();
    _addedController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void dispose() {
    _addedController.dispose();
    super.dispose();
  }

  Future<void> _handleAddToCart(BuildContext context) async {
    final cart = context.read<CartCubit>();
    final ok = cart.tryAddDish(widget.reel.dish);
    if (!ok) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your cart has items from another restaurant. Clear the cart to add this dish.'),
        ),
      );
      return;
    }
    setState(() => _showAdded = true);
    _addedController.forward(from: 0);
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _showAdded = false);
  }

  void _handleDoubleTap() {
    setState(() => _doubleTapLike = true);
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _doubleTapLike = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reel = widget.reel;
    final dish = reel.dish;
    final chips = _chipLabels(reel);
    final pop = dish.popularityScore;

    return GestureDetector(
      onDoubleTap: _handleDoubleTap,
      onTap: () => Navigator.pushNamed(
        context,
        '/customer/dish-detail',
        arguments: dish,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _FeedMediaBackground(
            mediaUrl: dish.mediaUrl,
            fallbackColor: _accentFromDishId(dish.id),
            isActive: widget.isActive,
            isMuted: widget.isMuted,
            pooled: widget.pooledVideo,
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  Color(0x66000000),
                  Color(0xDD000000),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.3, 0.65, 1.0],
              ),
            ),
          ),
          if (chips.isNotEmpty)
            Positioned(
              top: 100,
              left: 16,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: chips.map((tag) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                    ),
                    child: Text(
                      tag,
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 76, 88),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: Colors.black.withValues(alpha: 0.38),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 14),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          reel.restaurantName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (reel.restaurantRating != null) ...[
                        const SizedBox(width: 6),
                        RestaurantRatingBadge(
                          summary: reel.restaurantRating,
                          compact: true,
                          light: true,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dish.name,
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  if (dish.hasActivePromo) ...[
                    const SizedBox(height: 8),
                    DishPromoBadges(dish: dish, compact: true, light: true),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (pop > 0) ...[
                        const Icon(Icons.star_rounded, color: AppColors.gold, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Popular · $pop',
                          style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Text(
                          (dish.description?.trim().isNotEmpty ?? false)
                              ? dish.description!.trim()
                              : 'Tap for details',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 12,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (dish.displayDeliveryFee == 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'FREE DELIVERY',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ] else if (dish.displayDeliveryFee > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Delivery Rs ${dish.displayDeliveryFee.round()}',
                      style: GoogleFonts.dmSans(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      DishPromoPriceRow(
                        dish: dish,
                        priceStyle: GoogleFonts.bebasNeue(
                          color: Colors.white,
                          fontSize: 30,
                          letterSpacing: 1,
                        ),
                        strikeStyle: GoogleFonts.bebasNeue(
                          color: Colors.white70,
                          fontSize: 20,
                          letterSpacing: 0.5,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () => _handleAddToCart(context),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: _showAdded
                                ? const LinearGradient(
                                    colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
                                  )
                                : AppColors.accentGradient,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: (_showAdded ? AppColors.success : AppColors.accent).withValues(alpha: 0.45),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _showAdded ? Icons.check_rounded : Icons.add_shopping_cart_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _showAdded ? 'Added!' : 'Add to Cart',
                                style: GoogleFonts.dmSans(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                  ),
                ),
              ),
            ),
          ),
          if (_doubleTapLike)
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 400),
                builder: (_, val, __) => Transform.scale(
                  scale: val * 1.4,
                  child: Opacity(
                    opacity: val > 0.5 ? 2 - val * 2 : val * 2,
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: AppColors.accent,
                      size: 80,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FeedMediaBackground extends StatefulWidget {
  final String mediaUrl;
  final Color fallbackColor;
  final bool isActive;
  final bool isMuted;
  final VideoPlayerController? pooled;

  const _FeedMediaBackground({
    required this.mediaUrl,
    required this.fallbackColor,
    required this.isActive,
    required this.isMuted,
    this.pooled,
  });

  @override
  State<_FeedMediaBackground> createState() => _FeedMediaBackgroundState();
}

class _FeedMediaBackgroundState extends State<_FeedMediaBackground> {
  VideoPlayerController? _localVideo;
  bool _localReady = false;
  bool _localFailed = false;
  Timer? _localFallbackTimer;

  bool get _isVideo => reelLooksLikeVideoUrl(widget.mediaUrl.trim());

  @override
  void initState() {
    super.initState();
    if (_isVideo && widget.pooled != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncPooledPlayback();
      });
    } else if (_isVideo) {
      _scheduleLocalFallback();
    }
  }

  void _scheduleLocalFallback() {
    _localFallbackTimer?.cancel();
    if (widget.pooled != null) {
      final pooled = widget.pooled!;
      if (pooled.value.isInitialized) {
        _syncPooledPlayback();
        return;
      }
      void listener() {
        if (!mounted) return;
        if (pooled.value.isInitialized) {
          pooled.removeListener(listener);
          _localFallbackTimer?.cancel();
          setState(() {});
          _syncPooledPlayback();
        }
      }
      pooled.addListener(listener);
      _localFallbackTimer = Timer(const Duration(milliseconds: 1200), () {
        pooled.removeListener(listener);
        if (!mounted) return;
        if (!_localFailed && _localVideo == null && !pooled.value.isInitialized) {
          _initLocalVideo();
        }
      });
      return;
    }
    _localFallbackTimer = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      if (widget.pooled != null || _localVideo != null || _localFailed) return;
      _initLocalVideo();
    });
  }

  Future<void> _initLocalVideo() async {
    final url = widget.mediaUrl.trim();
    if (url.isEmpty) return;

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _localVideo = controller;

    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(true);
      await _applyLocalPlayback();
      setState(() => _localReady = true);
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      _localVideo = null;
      setState(() => _localFailed = true);
    }
  }

  Future<void> _applyLocalPlayback() async {
    final c = _localVideo;
    if (c == null || !c.value.isInitialized) return;
    await c.setVolume(widget.isMuted ? 0.0 : 1.0);
    if (widget.isActive) {
      await c.play();
    } else {
      await c.pause();
    }
  }

  Future<void> _syncPooledPlayback() async {
    final c = widget.pooled;
    if (c == null || !c.value.isInitialized) return;
    await c.setVolume(widget.isMuted ? 0.0 : 1.0);
    if (widget.isActive) {
      await c.play();
    } else {
      await c.pause();
    }
  }

  @override
  void didUpdateWidget(covariant _FeedMediaBackground oldWidget) {
    super.didUpdateWidget(oldWidget);

    final wasVideo = reelLooksLikeVideoUrl(oldWidget.mediaUrl.trim());
    final isVideo = reelLooksLikeVideoUrl(widget.mediaUrl.trim());

    if (widget.pooled != null && _localVideo != null) {
      _localFallbackTimer?.cancel();
      _disposeLocalVideo();
      _localReady = false;
      _localFailed = false;
    }

    if (oldWidget.mediaUrl != widget.mediaUrl) {
      _localFallbackTimer?.cancel();
      _disposeLocalVideo();
      _localReady = false;
      _localFailed = false;
      if (isVideo && widget.pooled != null) {
        _syncPooledPlayback();
      } else if (isVideo) {
        _scheduleLocalFallback();
      }
      return;
    }

    if (isVideo && widget.pooled != null) {
      if (oldWidget.pooled != widget.pooled ||
          oldWidget.isActive != widget.isActive ||
          oldWidget.isMuted != widget.isMuted ||
          !oldWidget.pooled!.value.isInitialized && widget.pooled!.value.isInitialized) {
        if (widget.pooled!.value.isInitialized) {
          _syncPooledPlayback();
          if (mounted) setState(() {});
        } else {
          _scheduleLocalFallback();
        }
      }
    } else if (isVideo && _localVideo != null && _localVideo!.value.isInitialized) {
      if (oldWidget.isActive != widget.isActive || oldWidget.isMuted != widget.isMuted) {
        _applyLocalPlayback();
      }
    } else if (wasVideo != isVideo && isVideo) {
      _scheduleLocalFallback();
    } else if (isVideo && widget.pooled == null && oldWidget.pooled != null) {
      _scheduleLocalFallback();
    }
  }

  void _disposeLocalVideo() {
    _localVideo?.dispose();
    _localVideo = null;
  }

  @override
  void dispose() {
    _localFallbackTimer?.cancel();
    _disposeLocalVideo();
    super.dispose();
  }

  Widget _imageLayer(String url) {
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      filterQuality: FilterQuality.low,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return ColoredBox(
          color: widget.fallbackColor,
          child: const Center(
            child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (_, __, ___) => ColoredBox(
        color: widget.fallbackColor,
        child: Center(
          child: Icon(Icons.restaurant_rounded, size: 72, color: Colors.white.withOpacity(0.35)),
        ),
      ),
    );
  }

  Widget _pooledVideoLayer(VideoPlayerController c) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: c,
      builder: (context, value, _) {
        if (!value.isInitialized) {
          return ColoredBox(
            color: widget.fallbackColor,
            child: const Center(
              child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
            ),
          );
        }
        final size = value.size;
        if (size.width == 0 || size.height == 0) {
          return ColoredBox(color: widget.fallbackColor);
        }
        return RepaintBoundary(
          child: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: VideoPlayer(c),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _localVideoLayer() {
    if (_localFailed) {
      return _imageLayer(widget.mediaUrl.trim());
    }
    final c = _localVideo;
    if (!_localReady || c == null || !c.value.isInitialized) {
      return ColoredBox(
        color: widget.fallbackColor,
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
        ),
      );
    }
    final size = c.value.size;
    if (size.width == 0 || size.height == 0) {
      return ColoredBox(color: widget.fallbackColor);
    }
    return RepaintBoundary(
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: VideoPlayer(c),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.mediaUrl.trim();
    if (url.isEmpty) {
      return ColoredBox(color: widget.fallbackColor);
    }

    if (_isVideo) {
      if (widget.pooled != null) {
        return _pooledVideoLayer(widget.pooled!);
      }
      return _localVideoLayer();
    }

    return _imageLayer(url);
  }
}

class _ActionRail extends StatelessWidget {
  final bool isMuted;
  final bool isLiked;
  final VoidCallback onMute;
  final VoidCallback onLike;
  final VoidCallback onShare;
  final FeedReel reel;

  const _ActionRail({
    required this.isMuted,
    required this.isLiked,
    required this.onMute,
    required this.onLike,
    required this.onShare,
    required this.reel,
  });

  @override
  Widget build(BuildContext context) {
    final pop = reel.dish.popularityScore;
    return Column(
      children: [
        _ActionButton(
          icon: isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          label: pop > 0 ? '$pop' : '—',
          color: isLiked ? AppColors.accent : Colors.white,
          onTap: onLike,
        ),
        const SizedBox(height: 20),
        _ActionButton(
          icon: Icons.chat_bubble_outline_rounded,
          label: 'Menu',
          color: Colors.white,
          onTap: () {},
        ),
        const SizedBox(height: 20),
        _ActionButton(
          icon: Icons.share_outlined,
          label: 'Share',
          color: Colors.white,
          onTap: onShare,
        ),
        const SizedBox(height: 20),
        _ActionButton(
          icon: isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          label: isMuted ? 'Muted' : 'Sound',
          color: isMuted ? AppColors.textMuted : Colors.white,
          onTap: onMute,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScrollDots extends StatelessWidget {
  final int count;
  final int current;

  const _ScrollDots({required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    const maxDots = 10;
    final visible = count <= maxDots ? count : maxDots;
    final start = count <= maxDots
        ? 0
        : (current - visible ~/ 2).clamp(0, count - visible);

    return Column(
      children: List.generate(visible, (i) {
        final index = start + i;
        final isActive = index == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(vertical: 2),
          width: isActive ? 4 : 3,
          height: isActive ? 20 : 6,
          decoration: BoxDecoration(
            color: isActive ? AppColors.accent : Colors.white.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
