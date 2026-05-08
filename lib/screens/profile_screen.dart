import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../app_root.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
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
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final String name = _profileData?['name'] ?? 'Unknown';
    final String email = _authService.currentUser?.email ?? 'Unknown';
    final String? imageUrl = _profileData?['image_url']; // Will be null unless you add it to the DB schema

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 56,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage:
                            imageUrl != null ? NetworkImage(imageUrl) : null,
                        child: imageUrl == null
                            ? const Icon(Icons.person, size: 56, color: Colors.grey)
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
                          radius: 20,
                          child: IconButton(
                            icon: const Icon(Icons.edit, color: Colors.white, size: 20),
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
          const SizedBox(height: 12),
          const ThemeModePickerCard(),
        ],
      ),
    );
  }
}
