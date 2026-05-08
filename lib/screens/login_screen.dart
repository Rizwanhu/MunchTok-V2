import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  final _authService = AuthService();

  bool _isLoading = false;
  bool _isLogin = true;
  String _selectedRole = 'customer';

  late AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  Future<void> _handleSubmit() async {
    if (_emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        (!_isLogin && _nameController.text.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        await _authService.signInWithEmail(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      } else {
        await _authService.signUpWithEmail(
          _emailController.text.trim(),
          _passwordController.text.trim(),
          _selectedRole,
          _nameController.text.trim(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Account created successfully'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_isLogin ? 'Login' : 'Signup'} failed',
            ),
          ),
        );
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();

    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,

      body: Stack(
        children: [
          // Animated Background Glow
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

          // Main UI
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
                          // Logo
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
                                Icons.local_fire_department_rounded,
                                color: Colors.white,
                                size: 48,
                              ),
                            ),
                          ),

                          const SizedBox(height: 26),

                          // Heading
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

                          // Name Field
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
                                  child: Text(
                                      'Customer'),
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

                          // Email
                          _buildField(
                            controller:
                            _emailController,
                            hint: 'Email Address',
                            icon: Icons.email,
                          ),

                          const SizedBox(height: 18),

                          // Password
                          _buildField(
                            controller:
                            _passwordController,
                            hint: 'Password',
                            icon: Icons.lock,
                            obscure: true,
                          ),

                          const SizedBox(height: 10),

                          // Forgot Password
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
                                  GoogleFonts
                                      .dmSans(
                                    color: AppColors
                                        .accentSoft,
                                    fontWeight:
                                    FontWeight
                                        .w600,
                                  ),
                                ),
                              ),
                            ),

                          const SizedBox(height: 18),

                          // Button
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
                                    .circular(
                                    18),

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
                                    color: Colors
                                        .white,
                                    strokeWidth:
                                    2.4,
                                  ),
                                )
                                    : Text(
                                  _isLogin
                                      ? 'LOGIN'
                                      : 'CREATE ACCOUNT',

                                  style:
                                  GoogleFonts
                                      .dmSans(
                                    color: Colors
                                        .white,
                                    fontSize:
                                    16,
                                    fontWeight:
                                    FontWeight
                                        .w700,
                                    letterSpacing:
                                    0.4,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 22),

                          // Toggle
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
                                  GoogleFonts
                                      .dmSans(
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
                                      GoogleFonts
                                          .dmSans(
                                        color:
                                        AppColors
                                            .accent,
                                        fontWeight:
                                        FontWeight
                                            .w700,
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

      decoration: _inputDecoration(
        hint,
        icon,
      ),
    );
  }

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
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),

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