import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Backgrounds
  static const Color bg = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF141414);
  static const Color surfaceAlt = Color(0xFF1E1E1E);
  static const Color card = Color(0xFF1A1A1A);
  static const Color border = Color(0xFF2A2A2A);

  // Brand Colors
  static const Color accent = Color(0xFFFF4500);
  static const Color accentGlow = Color(0x33FF4500);
  static const Color accentSoft = Color(0xFFFF6B35);

  static const Color gold = Color(0xFFFFB800);
  static const Color goldSoft = Color(0xFFFFC843);

  // Text
  static const Color textPrimary = Color(0xFFF5F0EB);
  static const Color textSecondary = Color(0xFF888888);
  static const Color textMuted = Color(0xFF555555);

  // Status Colors
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Gradients
  static const LinearGradient accentGradient = LinearGradient(
    colors: [
      Color(0xFFFF4500),
      Color(0xFFFF7A00),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [
      Color(0xFF0A0A0A),
      Color(0xFF1A0A00),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [
      Color(0xFF1E1E1E),
      Color(0xFF141414),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient videoOverlay = LinearGradient(
    colors: [
      Colors.transparent,
      Color(0xCC000000),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.4, 1.0],
  );

  static const Map<String, Color> statusColors = {
    'pending': warning,
    'confirmed': info,
    'preparing': Color(0xFF8B5CF6),
    'ready': success,
    'out_for_delivery': accent,
    'delivered': success,
    'cancelled': error,
  };
}

class AppTheme {
  static const ThemeMode defaultMode = ThemeMode.dark;

  // DARK THEME
  static ThemeData dark() {
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,

      scaffoldBackgroundColor: AppColors.bg,

      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        secondary: AppColors.gold,
        surface: AppColors.surface,
        error: AppColors.error,
      ),

      textTheme: _textTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.bebasNeue(
          fontSize: 26,
          color: AppColors.textPrimary,
          letterSpacing: 1.5,
        ),
        iconTheme: const IconThemeData(
          color: AppColors.textPrimary,
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.accent.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.accent : AppColors.textMuted,
          );
        }),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceAlt,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.accent,
            width: 1.5,
          ),
        ),

        hintStyle: GoogleFonts.dmSans(
          color: AppColors.textMuted,
          fontSize: 14,
        ),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),

          padding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 24,
          ),

          textStyle: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),

          elevation: 0,
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),

          side: const BorderSide(
            color: AppColors.border,
            width: 0.5,
          ),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 0.5,
        space: 0,
      ),
    );
  }

  // LIGHT THEME
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,

      colorScheme: colorScheme,

      scaffoldBackgroundColor: colorScheme.surface,

      textTheme: GoogleFonts.dmSansTextTheme(),

      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        centerTitle: true,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // TEXT THEME
  static TextTheme get _textTheme {
    return TextTheme(
      displayLarge: GoogleFonts.bebasNeue(
        fontSize: 72,
        color: AppColors.textPrimary,
        letterSpacing: 2,
      ),

      displayMedium: GoogleFonts.bebasNeue(
        fontSize: 48,
        color: AppColors.textPrimary,
        letterSpacing: 1.5,
      ),

      displaySmall: GoogleFonts.bebasNeue(
        fontSize: 36,
        color: AppColors.textPrimary,
        letterSpacing: 1,
      ),

      headlineLarge: GoogleFonts.bebasNeue(
        fontSize: 28,
        color: AppColors.textPrimary,
      ),

      headlineMedium: GoogleFonts.dmSans(
        fontSize: 22,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w800,
      ),

      headlineSmall: GoogleFonts.dmSans(
        fontSize: 18,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),

      titleLarge: GoogleFonts.dmSans(
        fontSize: 16,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),

      titleMedium: GoogleFonts.dmSans(
        fontSize: 15,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),

      bodyLarge: GoogleFonts.dmSans(
        fontSize: 15,
        color: AppColors.textPrimary,
      ),

      bodyMedium: GoogleFonts.dmSans(
        fontSize: 14,
        color: AppColors.textSecondary,
      ),

      labelLarge: GoogleFonts.dmSans(
        fontSize: 13,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),

      labelSmall: GoogleFonts.dmSans(
        fontSize: 11,
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

// Gradient Button
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool isLoading;
  final double? width;

  const GradientButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.isLoading = false,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,

      child: Container(
        width: width ?? double.infinity,
        height: 56,

        decoration: BoxDecoration(
          gradient: AppColors.accentGradient,

          borderRadius: BorderRadius.circular(14),

          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),

        child: Center(
          child: isLoading
              ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2.5,
            ),
          )
              : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
              ],

              Text(
                label,
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Status Badge
class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({
    super.key,
    required this.status,
  });

  String get _label =>
      status.replaceAll('_', ' ').toUpperCase();

  Color get _color =>
      AppColors.statusColors[status] ??
          AppColors.textSecondary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),

      decoration: BoxDecoration(
        color: _color.withOpacity(0.15),

        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: _color.withOpacity(0.5),
          width: 0.8,
        ),
      ),

      child: Text(
        _label,

        style: GoogleFonts.dmSans(
          color: _color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}