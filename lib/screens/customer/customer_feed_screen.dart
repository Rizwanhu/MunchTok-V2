import 'package:app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Mock data for demonstration
final List<Map<String, dynamic>> _mockDishes = [
  {
    'id': '1',
    'name': 'Dragon Roll Platter',
    'restaurant': 'Sakura House',
    'price': 480.0,
    'rating': 4.8,
    'reviews': 312,
    'description':
    'Eight pieces of tempura shrimp topped with avocado, drizzled with spicy mayo and eel sauce. An absolute crowd-pleaser.',
    'tags': ['Sushi', 'Seafood', 'Popular'],
    'videoColor': Color(0xFF1A0E00), // simulates video thumbnail bg
    'emoji': '🍣',
    'dietaryFlags': ['Gluten-Free Option'],
    'calories': 540,
    'prepTime': '15 min',
    'distance': '1.2 km',
  },
  {
    'id': '2',
    'name': 'Volcano Butter Chicken',
    'restaurant': 'Spice Theory',
    'price': 320.0,
    'rating': 4.9,
    'reviews': 891,
    'description':
    'Slow-cooked chicken thighs in an intensely flavored tomato-cream sauce with secret spices. Served with garlic naan.',
    'tags': ['Indian', 'Spicy', 'Trending'],
    'videoColor': Color(0xFF1A0500),
    'emoji': '🍛',
    'dietaryFlags': ['Gluten-Free'],
    'calories': 680,
    'prepTime': '20 min',
    'distance': '0.8 km',
  },
  {
    'id': '3',
    'name': 'The Smash Burger',
    'restaurant': 'Blaze & Co.',
    'price': 390.0,
    'rating': 4.7,
    'reviews': 1204,
    'description':
    'Double smash patty with American cheese, caramelized onions, signature sauce and house pickles on a brioche bun.',
    'tags': ['Burgers', 'American', 'Best Seller'],
    'videoColor': Color(0xFF0D0800),
    'emoji': '🍔',
    'dietaryFlags': [],
    'calories': 820,
    'prepTime': '12 min',
    'distance': '2.1 km',
  },
  {
    'id': '4',
    'name': 'Acai Paradise Bowl',
    'restaurant': 'Green Ritual',
    'price': 280.0,
    'rating': 4.6,
    'reviews': 447,
    'description':
    'Blended acai with banana base topped with granola, fresh mango, coconut flakes, honey drizzle and mixed berries.',
    'tags': ['Healthy', 'Vegan', 'Breakfast'],
    'videoColor': Color(0xFF0A0014),
    'emoji': '🍇',
    'dietaryFlags': ['Vegan', 'Gluten-Free'],
    'calories': 380,
    'prepTime': '8 min',
    'distance': '1.8 km',
  },
  {
    'id': '5',
    'name': 'Truffle Carbonara',
    'restaurant': 'Osteria Milano',
    'price': 550.0,
    'rating': 4.9,
    'reviews': 623,
    'description':
    'Handmade spaghetti alla carbonara with guanciale, pecorino, farm egg yolks and a generous shaving of black truffle.',
    'tags': ['Italian', 'Pasta', 'Premium'],
    'videoColor': Color(0xFF0D0A00),
    'emoji': '🍝',
    'dietaryFlags': [],
    'calories': 720,
    'prepTime': '18 min',
    'distance': '3.0 km',
  },
];

class DiscoveryFeedScreen extends StatefulWidget {
  const DiscoveryFeedScreen({super.key});

  @override
  State<DiscoveryFeedScreen> createState() => _DiscoveryFeedScreenState();
}

class _DiscoveryFeedScreenState extends State<DiscoveryFeedScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  int _cartCount = 2;
  bool _isMuted = false;
  bool _isLiked = false;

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
            itemCount: _mockDishes.length,
            itemBuilder: (ctx, i) {
              final dish = _mockDishes[i];
              return _DishVideoCard(
                dish: dish,
                isActive: i == _currentIndex,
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
              dish: _mockDishes[_currentIndex],
            ),
          ),
          // Scroll indicator dots
          Positioned(
            right: 6,
            top: MediaQuery.of(context).size.height * 0.45,
            child: _ScrollDots(
              count: _mockDishes.length,
              current: _currentIndex,
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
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
          onTap: () => Navigator.pushNamed(context, '/customer/cart'),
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
          onTap: () => Navigator.pushNamed(context, '/customer/search'),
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

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.95),
        border: const Border(
            top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: BottomNavigationBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        currentIndex: 0,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle:
        GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle:
        GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w500),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.play_circle_outline_rounded),
            activeIcon: Icon(Icons.play_circle_rounded),
            label: 'Feed',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore_rounded),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _DishVideoCard extends StatefulWidget {
  final Map<String, dynamic> dish;
  final bool isActive;
  final bool isMuted;

  const _DishVideoCard({
    required this.dish,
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
    final dish = widget.dish;
    final size = MediaQuery.of(context).size;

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
          // Simulated video background
          _SimulatedVideo(
            color: dish['videoColor'] as Color,
            emoji: dish['emoji'] as String,
            isActive: widget.isActive,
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

          // Top chips (tags)
          Positioned(
            top: 100,
            left: 16,
            child: Wrap(
              spacing: 6,
              children: (dish['tags'] as List<String>).map((tag) {
                return Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.2), width: 0.5),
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
                        dish['restaurant'] as String,
                        style: GoogleFonts.dmSans(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 4,
                        height: 4,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        dish['distance'] as String,
                        style: GoogleFonts.dmSans(
                          color: Colors.white.withOpacity(0.55),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Dish name
                  Text(
                    dish['name'] as String,
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Rating and cals row
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.gold, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${dish['rating']}',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        ' (${dish['reviews']})',
                        style: GoogleFonts.dmSans(
                          color: Colors.white.withOpacity(0.55),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.bolt_rounded,
                          color: AppColors.accentSoft, size: 15),
                      Text(
                        '${dish['calories']} cal',
                        style: GoogleFonts.dmSans(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.timer_outlined,
                          color: Colors.white54, size: 15),
                      Text(
                        ' ${dish['prepTime']}',
                        style: GoogleFonts.dmSans(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Price + Add to cart
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PKR ${dish['price'].toStringAsFixed(0)}',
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

class _SimulatedVideo extends StatefulWidget {
  final Color color;
  final String emoji;
  final bool isActive;

  const _SimulatedVideo({
    required this.color,
    required this.emoji,
    required this.isActive,
  });

  @override
  State<_SimulatedVideo> createState() => _SimulatedVideoState();
}

class _SimulatedVideoState extends State<_SimulatedVideo>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmer;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(
              0.3 * (_shimmer.value * 2 - 1),
              0.2 * (_shimmer.value * 2 - 1),
            ),
            radius: 1.2,
            colors: [
              widget.color.withRed(
                  (widget.color.red + 30 * _shimmer.value).toInt().clamp(0, 255)),
              widget.color,
              Colors.black,
            ],
          ),
        ),
        child: Center(
          child: Text(
            widget.emoji,
            style: const TextStyle(fontSize: 140),
          ),
        ),
      ),
    );
  }
}

class _ActionRail extends StatelessWidget {
  final bool isMuted;
  final bool isLiked;
  final VoidCallback onMute;
  final VoidCallback onLike;
  final VoidCallback onShare;
  final Map<String, dynamic> dish;

  const _ActionRail({
    required this.isMuted,
    required this.isLiked,
    required this.onMute,
    required this.onLike,
    required this.onShare,
    required this.dish,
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
          label: '${dish['reviews']}',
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
