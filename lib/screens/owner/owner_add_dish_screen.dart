import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/dish.dart';
import '../../services/owner_menu_service.dart';

class OwnerAddDishScreen extends StatefulWidget {
  const OwnerAddDishScreen({
    super.key,
    required this.restaurantId,
    this.existing,
  });

  final String restaurantId;
  final Dish? existing;

  bool get isEditing => existing != null;

  @override
  State<OwnerAddDishScreen> createState() => _OwnerAddDishScreenState();
}

class _OwnerAddDishScreenState extends State<OwnerAddDishScreen> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _deliveryFee = TextEditingController(text: '0');
  final _desc = TextEditingController();
  final _picker = ImagePicker();

  bool _busy = false;
  File? _file;
  String? _currentMediaUrl;
  final _flags = <String>{};

  @override
  void initState() {
    super.initState();
    final d = widget.existing;
    if (d != null) {
      _name.text = d.name;
      _price.text = d.price.toString();
      _deliveryFee.text = d.deliveryFee.toString();
      _desc.text = d.description ?? '';
      _currentMediaUrl = d.mediaUrl;
      _flags.addAll(d.dietaryFlags);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _deliveryFee.dispose();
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
    final deliveryFee = num.tryParse(_deliveryFee.text.trim()) ?? 0;

    if (name.isEmpty || price == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and price are required')),
      );
      return;
    }

    if (!widget.isEditing && _file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a video for this dish')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      String mediaUrl = _currentMediaUrl ?? '';
      if (_file != null) {
        mediaUrl = await OwnerMenuService.instance.uploadDishMedia(
          restaurantId: widget.restaurantId,
          file: _file!,
        );
      }

      if (mediaUrl.trim().isEmpty) {
        throw StateError('Media URL is missing');
      }

      final description = _desc.text.trim().isEmpty ? null : _desc.text.trim();

      if (widget.isEditing) {
        await OwnerMenuService.instance.updateDish(
          dishId: widget.existing!.id,
          name: name,
          price: price,
          deliveryFee: deliveryFee < 0 ? 0 : deliveryFee,
          mediaUrl: _file != null ? mediaUrl : null,
          description: description,
          dietaryFlags: _flags.toList(),
        );
      } else {
        await OwnerMenuService.instance.createDish(
          restaurantId: widget.restaurantId,
          name: name,
          price: price,
          deliveryFee: deliveryFee < 0 ? 0 : deliveryFee,
          mediaUrl: mediaUrl,
          description: description,
          dietaryFlags: _flags.toList(),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.isEditing ? 'Dish updated' : 'Dish added')),
      );
      Navigator.of(context).pop(true);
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
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit dish' : 'Add dish')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Basics', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Dish name'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Price (Rs)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _deliveryFee,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Delivery fee (Rs)',
                      hintText: '0 = free delivery on feed',
                      helperText: 'Customers pay this once per order (max fee in cart). Use 0 for free delivery.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _desc,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(labelText: 'Description'),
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
                  Text('Dietary flags', style: Theme.of(context).textTheme.titleMedium),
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
                  Text('Video', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pickMedia,
                    icon: const Icon(Icons.video_library),
                    label: Text(
                      _file != null
                          ? 'Change video'
                          : widget.isEditing
                              ? 'Replace video'
                              : 'Pick video',
                    ),
                  ),
                  if (_file != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'New file: ${_file!.path.split(Platform.pathSeparator).last}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ] else if (_currentMediaUrl != null && _currentMediaUrl!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Current video saved',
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
                  : Text(widget.isEditing ? 'Save changes' : 'Save dish'),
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
    const all = [
      'vegetarian',
      'vegan',
      'spicy',
      'halal',
      'gluten-free',
      'dessert',
      'breakfast',
      'drinks',
    ];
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
