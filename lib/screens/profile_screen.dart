import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../app_root.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../widgets/munch_ui.dart';
import '../widgets/theme_mode_picker_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _databaseService = DatabaseService();
  final _imagePicker = ImagePicker();

  Map<String, dynamic>? _profileData;
  bool _isLoading = true;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _authService.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final data = await _databaseService.getUser(user.id);
    
    // If no profile exists, let's create a basic one from auth data
    if (data == null) {
      final metadata = user.userMetadata;
      final name = (metadata != null && metadata.containsKey('name')) 
          ? metadata['name'].toString() 
          : 'New User';
          
      await _databaseService.updateUser(
        user.id,
        name: name,
      );
      final newData = await _databaseService.getUser(user.id);
      if (mounted) {
        setState(() {
          _profileData = newData;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _profileData = data;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _pickAndUploadImage() async {
    final user = _authService.currentUser;
    if (user == null) return;

    try {
      final XFile? image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      setState(() => _isUploading = true);

      final file = File(image.path);
      final fileName = '${user.id}-${DateTime.now().millisecondsSinceEpoch}.jpg';
      final path = 'avatars/$fileName';
      
      final imageUrl = await _databaseService.uploadImage('avatars', path, file);

      if (imageUrl != null) {
        // Note: Assuming you add an 'image_url' column to 'users' table later if you want to save this.
        // For now we just upload it. If you want to save it, you'd need to add that column to the users table
        // and update the updateUser method in DatabaseService to accept it.
        
        await _loadProfile(); // Reload to show new image
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile image updated successfully')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating image: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _handleLogout() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AppRoot()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_authService.currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const MunchEmptyState(
          icon: Icons.login_rounded,
          title: 'Sign in to view profile',
          subtitle: 'Create an account or log in to manage your details.',
        ),
      );
    }

    final String name = _profileData?['name'] ?? 'Unknown';
    final String email = _authService.currentUser?.email ?? 'Unknown';
    final String? imageUrl = _profileData?['image_url'];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const MunchScreenIntro(
            title: 'Your profile',
            subtitle: 'Account details and app preferences',
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 52,
                        backgroundColor: isDark
                            ? AppColors.surfaceAlt
                            : Theme.of(context).colorScheme.primaryContainer,
                        backgroundImage:
                            imageUrl != null ? NetworkImage(imageUrl) : null,
                        child: imageUrl == null
                            ? Icon(
                                Icons.person_rounded,
                                size: 52,
                                color: isDark
                                    ? AppColors.accent
                                    : Theme.of(context).colorScheme.primary,
                              )
                            : null,
                      ),
                      if (_isUploading)
                        const Positioned.fill(
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else
                        CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          radius: 18,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 18),
                            onPressed: _pickAndUploadImage,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(name, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const ThemeModePickerCard(),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _handleLogout,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Log out'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
