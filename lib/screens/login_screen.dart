import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_root.dart';
import '../services/app_prefs.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {

  // ================= CONTROLLERS =================

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  final _authService = AuthService();

  bool _isLoading = false;
  bool _isLogin = true;

  String _selectedRole = 'customer';

  late AnimationController _controller;

  // ================= INIT =================

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  // ================= BEAUTIFUL POPUP =================

  void _showMessage({
    required String title,
    required String message,
    bool isError = true,
  }) {

    showGeneralDialog(
      context: context,

      barrierDismissible: true,
      barrierLabel: '',

      barrierColor: Colors.black.withOpacity(0.65),

      transitionDuration:
      const Duration(milliseconds: 350),

      pageBuilder: (_, __, ___) {

        return SafeArea(
          child: Center(

            child: SingleChildScrollView(

              padding:
              const EdgeInsets.symmetric(
                horizontal: 26,
                vertical: 24,
              ),

              child: Container(

                constraints: const BoxConstraints(
                  maxWidth: 420,
                ),

                padding: const EdgeInsets.all(24),

                decoration: BoxDecoration(
                  color:
                  AppColors.surface.withOpacity(0.96),

                  borderRadius:
                  BorderRadius.circular(28),

                  border: Border.all(
                    color: isError
                        ? AppColors.error
                        .withOpacity(0.35)
                        : AppColors.success
                        .withOpacity(0.35),
                  ),

                  boxShadow: [
                    BoxShadow(
                      color: (isError
                          ? AppColors.error
                          : AppColors.success)
                          .withOpacity(0.22),

                      blurRadius: 30,
                      spreadRadius: 2,
                    ),
                  ],
                ),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [

                    // ICON
                    Container(
                      width: 78,
                      height: 78,

                      decoration: BoxDecoration(
                        shape: BoxShape.circle,

                        color: (isError
                            ? AppColors.error
                            : AppColors.success)
                            .withOpacity(0.12),
                      ),

                      child: Icon(
                        isError
                            ? Icons.close_rounded
                            : Icons.check_rounded,

                        size: 42,

                        color: isError
                            ? AppColors.error
                            : AppColors.success,
                      ),
                    ),

                    const SizedBox(height: 22),

                    // TITLE
                    Text(
                      title,

                      textAlign: TextAlign.center,

                      style:
                      GoogleFonts.bebasNeue(
                        color: Colors.white,

                        fontSize: 34,
                        letterSpacing: 1.5,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // MESSAGE
                    Text(
                      message,

                      textAlign: TextAlign.center,

                      style: GoogleFonts.dmSans(
                        color:
                        AppColors.textSecondary,

                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // BUTTON
                    GestureDetector(

                      onTap: () {
                        Navigator.pop(context);
                      },

                      child: Container(
                        width: double.infinity,
                        height: 54,

                        decoration: BoxDecoration(
                          gradient:
                          AppColors.accentGradient,

                          borderRadius:
                          BorderRadius.circular(
                              18),

                          boxShadow: [
                            BoxShadow(
                              color: AppColors
                                  .accent
                                  .withOpacity(0.35),

                              blurRadius: 18,

                              offset:
                              const Offset(0, 8),
                            ),
                          ],
                        ),

                        child: Center(
                          child: Text(
                            'OK',

                            style:
                            GoogleFonts.dmSans(
                              color: Colors.white,

                              fontSize: 15,

                              fontWeight:
                              FontWeight.w700,

                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },

      transitionBuilder:
          (_, animation, __, child) {

        return Transform.scale(

          scale: Curves.easeOutBack
              .transform(animation.value),

          child: Opacity(
            opacity: animation.value,
            child: child,
          ),
        );
      },
    );
  }

  // ================= LOGIN / SIGNUP =================

  Future<void> _handleSubmit() async {

    // VALIDATION
    if (_emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        (!_isLogin &&
            _nameController.text.isEmpty)) {

      _showMessage(
        title: 'MISSING FIELDS',
        message:
        'Please fill all required fields.',
      );

      return;
    }

    setState(() => _isLoading = true);

    try {

      // ================= LOGIN =================

      if (_isLogin) {

        final role =
        await _authService.signInWithEmail(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );

        // Ensure role is persisted for AppRoot routing.
        await AppPrefs.setRole(role);

        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AppRoot()),
              (_) => false,
        );

      }

      // ================= SIGNUP =================

      else {

        await _authService.signUpWithEmail(
          _emailController.text.trim(),
          _passwordController.text.trim(),
          _selectedRole,
          _nameController.text.trim(),
        );

        if (mounted) {

          _showMessage(
            title: 'ACCOUNT CREATED',
            message:
            'Your account has been created successfully.\nPlease login to continue.',
            isError: false,
          );

          _emailController.clear();
          _passwordController.clear();
          _nameController.clear();

          await Future.delayed(
            const Duration(milliseconds: 1800),
          );

          if (!mounted) return;
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }

          setState(() {
            _isLogin = true;
          });
        }
      }

    }

    // ================= ERRORS =================

    catch (e) {

      if (mounted) {

        String errorMessage = e.toString();

        if (errorMessage.contains(
            'Invalid login credentials')) {

          errorMessage =
          'Incorrect email or password.';
        }

        else if (errorMessage.contains(
            'Email not confirmed')) {

          errorMessage =
          'Please verify your email first.';
        }

        else if (errorMessage.contains(
            'User already registered')) {

          errorMessage =
          'An account already exists with this email.';
        }

        else if (errorMessage.contains(
            'Password should be at least')) {

          errorMessage =
          'Password must be at least 6 characters.';
        }

        else if (errorMessage.contains(
            'Unable to validate email')) {

          errorMessage =
          'Please enter a valid email address.';
        }

        else if (errorMessage.contains(
            'network')) {

          errorMessage =
          'Please check your internet connection.';
        }

        _showMessage(
          title: _isLogin
              ? 'LOGIN FAILED'
              : 'SIGNUP FAILED',

          message: errorMessage,
        );
      }
    }

    finally {

      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ================= DISPOSE =================

  @override
  void dispose() {

    _controller.dispose();

    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();

    super.dispose();
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,

      body: Stack(
        children: [

          // Animated Glow
          AnimatedBuilder(
            animation: _controller,

            builder: (_, __) {
              return Positioned(
                top: 100,
                left: -50 +
                    (_controller.value * 100),

                child: Container(
                  width: 240,
                  height: 240,

                  decoration: BoxDecoration(
                    shape: BoxShape.circle,

                    color: AppColors.accent
                        .withOpacity(0.15),
                  ),
                ),
              );
            },
          ),

          Positioned(
            bottom: -60,
            right: -40,

            child: Container(
              width: 220,
              height: 220,

              decoration: BoxDecoration(
                shape: BoxShape.circle,

                color: AppColors.gold
                    .withOpacity(0.08),
              ),
            ),
          ),

          // MAIN UI
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                const EdgeInsets.symmetric(
                  horizontal: 24,
                ),

                child: ClipRRect(
                  borderRadius:
                  BorderRadius.circular(28),

                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: 16,
                      sigmaY: 16,
                    ),

                    child: Container(
                      padding:
                      const EdgeInsets.all(28),

                      decoration: BoxDecoration(
                        color: Colors.white
                            .withOpacity(0.06),

                        borderRadius:
                        BorderRadius.circular(28),

                        border: Border.all(
                          color: Colors.white
                              .withOpacity(0.08),
                        ),
                      ),

                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,

                        children: [

                          // LOGO
                          Center(
                            child: Container(
                              width: 88,
                              height: 88,

                              decoration: BoxDecoration(
                                gradient: AppColors
                                    .accentGradient,

                                borderRadius:
                                BorderRadius
                                    .circular(24),

                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors
                                        .accent
                                        .withOpacity(
                                        0.45),

                                    blurRadius: 30,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),

                              child: const Icon(
                                Icons
                                    .local_fire_department_rounded,
                                color: Colors.white,
                                size: 48,
                              ),
                            ),
                          ),

                          const SizedBox(height: 26),

                          // TITLE
                          Center(
                            child: Text(
                              _isLogin
                                  ? 'WELCOME BACK'
                                  : 'CREATE ACCOUNT',

                              style:
                              GoogleFonts.bebasNeue(
                                color: AppColors
                                    .textPrimary,
                                fontSize: 42,
                                letterSpacing: 2,
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          Center(
                            child: Text(
                              _isLogin
                                  ? 'Login to continue exploring food'
                                  : 'Join the next-gen food experience',

                              textAlign:
                              TextAlign.center,

                              style:
                              GoogleFonts.dmSans(
                                color: AppColors
                                    .textSecondary,
                                fontSize: 14,
                              ),
                            ),
                          ),

                          const SizedBox(height: 34),

                          // NAME
                          if (!_isLogin) ...[

                            _buildField(
                              controller:
                              _nameController,
                              hint: 'Full Name',
                              icon: Icons.person,
                            ),

                            const SizedBox(
                                height: 18),

                            DropdownButtonFormField<
                                String>(
                              value: _selectedRole,

                              dropdownColor:
                              AppColors.surface,

                              style:
                              GoogleFonts.dmSans(
                                color: Colors.white,
                              ),

                              decoration:
                              _inputDecoration(
                                'Select Role',
                                Icons.badge,
                              ),

                              items: const [
                                DropdownMenuItem(
                                  value:
                                  'customer',
                                  child:
                                  Text('Customer'),
                                ),

                                DropdownMenuItem(
                                  value: 'owner',
                                  child: Text(
                                      'Restaurant Owner'),
                                ),
                              ],

                              onChanged: (v) {
                                if (v != null) {
                                  setState(() {
                                    _selectedRole =
                                        v;
                                  });
                                }
                              },
                            ),

                            const SizedBox(
                                height: 18),
                          ],

                          // EMAIL
                          _buildField(
                            controller:
                            _emailController,
                            hint: 'Email Address',
                            icon: Icons.email,
                          ),

                          const SizedBox(height: 18),

                          // PASSWORD
                          _buildField(
                            controller:
                            _passwordController,
                            hint: 'Password',
                            icon: Icons.lock,
                            obscure: true,
                          ),

                          const SizedBox(height: 10),

                          // FORGOT PASSWORD
                          if (_isLogin)
                            Align(
                              alignment:
                              Alignment.centerRight,

                              child: TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,

                                    MaterialPageRoute(
                                      builder: (_) =>
                                      const ForgotPasswordScreen(),
                                    ),
                                  );
                                },

                                child: Text(
                                  'Forgot Password?',

                                  style:
                                  GoogleFonts.dmSans(
                                    color: AppColors
                                        .accentSoft,

                                    fontWeight:
                                    FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),

                          const SizedBox(height: 18),

                          // BUTTON
                          GestureDetector(
                            onTap: _isLoading
                                ? null
                                : _handleSubmit,

                            child: Container(
                              width: double.infinity,
                              height: 58,

                              decoration:
                              BoxDecoration(
                                gradient:
                                AppColors
                                    .accentGradient,

                                borderRadius:
                                BorderRadius
                                    .circular(18),

                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors
                                        .accent
                                        .withOpacity(
                                        0.4),

                                    blurRadius: 20,

                                    offset:
                                    const Offset(
                                        0,
                                        10),
                                  ),
                                ],
                              ),

                              child: Center(
                                child: _isLoading

                                    ? const SizedBox(
                                  width: 24,
                                  height: 24,

                                  child:
                                  CircularProgressIndicator(
                                    color:
                                    Colors.white,
                                    strokeWidth:
                                    2.4,
                                  ),
                                )

                                    : Text(
                                  _isLogin
                                      ? 'LOGIN'
                                      : 'CREATE ACCOUNT',

                                  style:
                                  GoogleFonts.dmSans(
                                    color:
                                    Colors.white,

                                    fontSize: 16,

                                    fontWeight:
                                    FontWeight.w700,

                                    letterSpacing:
                                    0.4,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 22),

                          // TOGGLE
                          Center(
                            child: TextButton(
                              onPressed: () {
                                setState(() {
                                  _isLogin =
                                  !_isLogin;
                                });
                              },

                              child: RichText(
                                text: TextSpan(
                                  text: _isLogin
                                      ? 'Don\'t have an account? '
                                      : 'Already have an account? ',

                                  style:
                                  GoogleFonts.dmSans(
                                    color: AppColors
                                        .textSecondary,

                                    fontSize: 14,
                                  ),

                                  children: [

                                    TextSpan(
                                      text: _isLogin
                                          ? 'Sign Up'
                                          : 'Login',

                                      style:
                                      GoogleFonts.dmSans(
                                        color:
                                        AppColors
                                            .accent,

                                        fontWeight:
                                        FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= TEXTFIELD =================

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
  }) {

    return TextField(
      controller: controller,
      obscureText: obscure,

      style: GoogleFonts.dmSans(
        color: Colors.white,
      ),

      decoration:
      _inputDecoration(hint, icon),
    );
  }

  // ================= INPUT STYLE =================

  InputDecoration _inputDecoration(
      String hint,
      IconData icon,
      ) {

    return InputDecoration(
      hintText: hint,

      hintStyle: GoogleFonts.dmSans(
        color: AppColors.textMuted,
      ),

      filled: true,
      fillColor: AppColors.surfaceAlt,

      prefixIcon: Icon(
        icon,
        color: AppColors.textSecondary,
      ),

      border: OutlineInputBorder(
        borderRadius:
        BorderRadius.circular(18),

        borderSide: BorderSide.none,
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius:
        BorderRadius.circular(18),

        borderSide: const BorderSide(
          color: AppColors.accent,
          width: 1.4,
        ),
      ),

      contentPadding:
      const EdgeInsets.symmetric(
        vertical: 18,
        horizontal: 18,
      ),
    );
  }
}