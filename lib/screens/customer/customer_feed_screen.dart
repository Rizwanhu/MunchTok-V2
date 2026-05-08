import 'package:app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';

import 'customer_search_results_screen.dart';
import '../../models/feed_reel.dart';
import '../../services/customer_feed_service.dart';

class CustomerFeedScreen extends StatefulWidget {
  const CustomerFeedScreen({
    super.key,
    required this.onOpenCartTab,
  });

  /// Switches the `CustomerShell` tab to Cart.
  final VoidCallback onOpenCartTab;

  @override
  State<CustomerFeedScreen> createState() => _CustomerFeedScreenState();
}

class _CustomerFeedScreenState extends State<CustomerFeedScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  final int _cartCount = 2;
  bool _isMuted = false;
  bool _isLiked = false;
  Future<List<FeedReel>>? _future;

  @override
  void initState() {
    super.initState();
    _future = CustomerFeedService.instance.fetchFeed();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          FutureBuilder<List<FeedReel>>(
            future: _future,
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final reels = snap.data ?? const <FeedReel>[];
              if (reels.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.video_library_outlined,
                          size: 56,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No reels yet',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Ask restaurants to upload dishes with videos — they will show up here.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () {
                            setState(() {
                              _future = CustomerFeedService.instance.fetchFeed();
                            });
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Refresh'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final safeIndex =
                  _currentIndex.clamp(0, (reels.length - 1).clamp(0, 999999));

              return Stack(
                children: [
                  // Video pages
                  PageView.builder(
                    controller: _pageController,
                    scrollDirection: Axis.vertical,
                    onPageChanged: (i) {
                      setState(() {
                        _currentIndex = i;
                        _isLiked = false;
                      });
                    },
                    itemCount: reels.length,
                    itemBuilder: (ctx, i) {
                      final reel = reels[i];
                      return _DishVideoCard(
                        reel: reel,
                        isActive: i == safeIndex,
                        isMuted: _isMuted,
                      );
                    },
                  ),
                  // Right action rail
                  Positioned(
                    right: 12,
                    bottom: 120,
                    child: _ActionRail(
                      isMuted: _isMuted,
                      isLiked: _isLiked,
                      onMute: () => setState(() => _isMuted = !_isMuted),
                      onLike: () => setState(() => _isLiked = !_isLiked),
                      onShare: () {},
                      reel: reels[safeIndex],
                    ),
                  ),
                  // Scroll indicator dots
                  Positioned(
                    right: 6,
                    top: MediaQuery.of(context).size.height * 0.45,
                    child: _ScrollDots(
                      count: reels.length,
                      current: safeIndex,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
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
        // Cart button
        GestureDetector(
          onTap: () => widget.onOpenCartTab(),
          child: Stack(
            children: [
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.all(10),
                child: const Icon(Icons.shopping_bag_outlined,
                    color: Colors.white, size: 26),
              ),
              if (_cartCount > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$_cartCount',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Search button
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const CustomerSearchResultsScreen(initialQuery: ''),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(10),
            child:
            const Icon(Icons.search_rounded, color: Colors.white, size: 26),
          ),
        ),
      ],
    );
  }
}

class _DishVideoCard extends StatefulWidget {
  final FeedReel reel;
  final bool isActive;
  final bool isMuted;

  const _DishVideoCard({
    required this.reel,
    required this.isActive,
    required this.isMuted,
  });

  @override
  State<_DishVideoCard> createState() => _DishVideoCardState();
}

class _DishVideoCardState extends State<_DishVideoCard>
    with SingleTickerProviderStateMixin {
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

  void _handleAddToCart() async {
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

    return GestureDetector(
      onDoubleTap: _handleDoubleTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _ReelVideo(
            url: dish.mediaUrl,
            isActive: widget.isActive,
            isMuted: widget.isMuted,
          ),

          // Gradient overlay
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

          if (dish.dietaryFlags.isNotEmpty)
            Positioned(
              top: 100,
              left: 16,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: dish.dietaryFlags.take(3).map((tag) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 0.5,
                      ),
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

          // Bottom content
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Padding(
              padding:
              const EdgeInsets.fromLTRB(20, 0, 80, 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Restaurant name
                  Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.storefront_rounded,
                            color: Colors.white, size: 14),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        reel.restaurantName,
                        style: GoogleFonts.dmSans(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Dish name
                  Text(
                    dish.name,
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if ((dish.description ?? '').trim().isNotEmpty)
                    Text(
                      dish.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 13,
                        height: 1.25,
                      ),
                    ),
                  const SizedBox(height: 14),
                  // Price + Add to cart
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PKR ${dish.price.toStringAsFixed(0)}',
                            style: GoogleFonts.bebasNeue(
                              color: Colors.white,
                              fontSize: 30,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: _handleAddToCart,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: _showAdded
                                ? const LinearGradient(
                              colors: [
                                Color(0xFF22C55E),
                                Color(0xFF16A34A)
                              ],
                            )
                                : AppColors.accentGradient,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: (_showAdded
                                    ? AppColors.success
                                    : AppColors.accent)
                                    .withOpacity(0.45),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _showAdded
                                    ? Icons.check_rounded
                                    : Icons.add_shopping_cart_rounded,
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

          // Double tap like animation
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

class _ReelVideo extends StatefulWidget {
  const _ReelVideo({
    required this.url,
    required this.isActive,
    required this.isMuted,
  });

  final String url;
  final bool isActive;
  final bool isMuted;

  @override
  State<_ReelVideo> createState() => _ReelVideoState();
}

class _ReelVideoState extends State<_ReelVideo> {
  VideoPlayerController? _controller;
  Future<void>? _initFuture;

  @override
  void initState() {
    super.initState();
    _maybeInit();
  }

  @override
  void didUpdateWidget(covariant _ReelVideo oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.url != widget.url) {
      _disposeController();
      _maybeInit();
      return;
    }

    _syncPlayback();
  }

  void _maybeInit() {
    final url = widget.url.trim();
    if (url.isEmpty) return;

    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    controller.setLooping(true);
    _controller = controller;
    _initFuture = controller.initialize().then((_) {
      if (!mounted) return;
      _syncPlayback();
      setState(() {});
    });
  }

  void _syncPlayback() {
    final c = _controller;
    if (c == null) return;

    c.setVolume(widget.isMuted ? 0 : 1);
    if (widget.isActive) {
      if (!c.value.isPlaying) {
        c.play();
      }
    } else {
      if (c.value.isPlaying) {
        c.pause();
      }
    }
  }

  void _disposeController() {
    final c = _controller;
    _controller = null;
    _initFuture = null;
    c?.dispose();
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final initFuture = _initFuture;

    if (c == null || initFuture == null) {
      return Container(color: Colors.black);
    }

    return FutureBuilder<void>(
      future: initFuture,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done || !c.value.isInitialized) {
          return Container(
            color: Colors.black,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: c.value.size.width,
            height: c.value.size.height,
            child: VideoPlayer(c),
          ),
        );
      },
    );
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
    return Column(
      children: [
        _ActionButton(
          icon: isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          label: '4.8k',
          color: isLiked ? AppColors.accent : Colors.white,
          onTap: onLike,
        ),
        const SizedBox(height: 20),
        _ActionButton(
          icon: Icons.chat_bubble_outline_rounded,
          label: 'Chat',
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
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
              borderRadius: BorderRadius.circular(14),
              border:
              Border.all(color: Colors.white.withOpacity(0.12), width: 0.5),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.dmSans(
              color: Colors.white.withOpacity(0.75),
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
    return Column(
      children: List.generate(count, (i) {
        final isActive = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(vertical: 2),
          width: 3,
          height: isActive ? 18 : 6,
          decoration: BoxDecoration(
            color: isActive ? AppColors.accent : Colors.white.withOpacity(0.3),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
