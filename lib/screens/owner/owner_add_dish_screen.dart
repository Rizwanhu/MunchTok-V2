import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/owner_menu_service.dart';

class OwnerAddDishScreen extends StatefulWidget {
  const OwnerAddDishScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  State<OwnerAddDishScreen> createState() => _OwnerAddDishScreenState();
}

class _OwnerAddDishScreenState extends State<OwnerAddDishScreen> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _desc = TextEditingController();
  final _picker = ImagePicker();

  bool _busy = false;
  File? _file;
  final _flags = <String>{};

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickMedia() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _file = File(picked.path));
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final price = num.tryParse(_price.text.trim());
    final file = _file;

    if (name.isEmpty || price == null || file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name, price, and media are required')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final mediaUrl = await OwnerMenuService.instance.uploadDishMedia(
        restaurantId: widget.restaurantId,
        file: file,
      );

      await OwnerMenuService.instance.createDish(
        restaurantId: widget.restaurantId,
        name: name,
        price: price,
        mediaUrl: mediaUrl,
        description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        dietaryFlags: _flags.toList(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dish added')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add dish')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Basics',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Dish name',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Price',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Description',
            ),
          ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dietary flags',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  _Flags(
                    selected: _flags,
                    onToggle: (f) {
                      setState(() {
                        if (_flags.contains(f)) {
                          _flags.remove(f);
                        } else {
                          _flags.add(f);
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Media',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pickMedia,
                    icon: const Icon(Icons.video_library),
                    label: Text(_file == null ? 'Pick video' : 'Change video'),
                  ),
                  if (_file != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Selected: ${_file!.path.split(Platform.pathSeparator).last}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    Text(
                      'Tip: vertical (9:16) videos look best in the feed.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save dish'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Flags extends StatelessWidget {
  const _Flags({required this.selected, required this.onToggle});

  final Set<String> selected;
  final void Function(String flag) onToggle;

  @override
  Widget build(BuildContext context) {
    const all = ['vegetarian', 'spicy', 'halal', 'vegan', 'gluten-free'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: all
          .map(
            (f) => FilterChip(
              label: Text(f),
              selected: selected.contains(f),
              onSelected: (_) => onToggle(f),
            ),
          )
          .toList(),
    );
  }
}

