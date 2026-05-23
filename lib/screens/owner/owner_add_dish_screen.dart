import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/dish.dart';
import '../../models/promo_code.dart';
import '../../services/owner_menu_service.dart';
import '../../services/promo_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/munch_ui.dart';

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
  final _promoPercent = TextEditingController();
  final _promoCode = TextEditingController();
  final _picker = ImagePicker();

  bool _busy = false;
  bool _promoEnabled = false;
  bool _promoFreeDelivery = false;
  PromoCode? _existingPromo;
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
      _loadPromo(d.id);
    }
  }

  Future<void> _loadPromo(String dishId) async {
    final promo = await PromoService.instance.fetchForDishEditor(dishId);
    if (!mounted || promo == null) return;
    setState(() {
      _existingPromo = promo;
      if (promo.isLive) {
        _promoEnabled = true;
        _promoFreeDelivery = promo.freeDelivery;
        if (promo.discountPercent != null && promo.discountPercent! > 0) {
          _promoPercent.text = promo.discountPercent.toString();
        }
        if (promo.code != null && promo.code!.trim().isNotEmpty) {
          _promoCode.text = promo.code!;
        }
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _deliveryFee.dispose();
    _desc.dispose();
    _promoPercent.dispose();
    _promoCode.dispose();
    super.dispose();
  }

  bool get _promoHasBenefit {
    final pct = int.tryParse(_promoPercent.text.trim()) ?? 0;
    return pct > 0 || _promoFreeDelivery;
  }

  Future<void> _endPromoNow() async {
    final dishId = widget.existing?.id;
    if (dishId == null) return;
    setState(() => _busy = true);
    try {
      await PromoService.instance.endPromoForDish(dishId);
      if (!mounted) return;
      setState(() {
        _existingPromo = _existingPromo?.copyWith(isActive: false) ??
            _existingPromo;
        _promoEnabled = false;
        _promoPercent.clear();
        _promoCode.clear();
        _promoFreeDelivery = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Promo ended — hidden from customers')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not end promo: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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

    if (_promoEnabled && !_promoHasBenefit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Promo needs a discount % or free delivery'),
        ),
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
      final normalizedDeliveryFee = deliveryFee < 0 ? 0 : deliveryFee;
      String dishId;

      if (widget.isEditing) {
        dishId = widget.existing!.id;
        await OwnerMenuService.instance.updateDish(
          dishId: dishId,
          name: name,
          price: price,
          deliveryFee: normalizedDeliveryFee,
          mediaUrl: _file != null ? mediaUrl : null,
          description: description,
          dietaryFlags: _flags.toList(),
        );
      } else {
        dishId = await OwnerMenuService.instance.createDish(
          restaurantId: widget.restaurantId,
          name: name,
          price: price,
          deliveryFee: normalizedDeliveryFee,
          mediaUrl: mediaUrl,
          description: description,
          dietaryFlags: _flags.toList(),
        );
      }

      if (_promoEnabled && _promoHasBenefit) {
        final pctRaw = int.tryParse(_promoPercent.text.trim());
        final pct = (pctRaw != null && pctRaw > 0) ? pctRaw : null;
        await PromoService.instance.saveDishPromo(
          dishId: dishId,
          restaurantId: widget.restaurantId,
          discountPercent: pct,
          discountAmount: null,
          freeDelivery: _promoFreeDelivery,
          code: _promoCode.text.trim().isEmpty ? null : _promoCode.text.trim(),
        );
      } else if (widget.isEditing && _existingPromo?.isActive == true) {
        await PromoService.instance.endPromoForDish(dishId);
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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          MunchScreenIntro(
            title: widget.isEditing ? 'Edit dish' : 'New dish',
            subtitle: widget.isEditing
                ? 'Update details, delivery fee, or replace the reel video'
                : 'Add a dish with video — it appears in the customer feed',
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const MunchAccentAvatar(icon: Icons.restaurant_menu, radius: 18),
                      const SizedBox(width: 10),
                      Text('Basics', style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 14),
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
                  Row(
                    children: [
                      const MunchAccentAvatar(icon: Icons.local_offer_outlined, radius: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('Promo', style: Theme.of(context).textTheme.titleMedium),
                      ),
                      Switch.adaptive(
                        value: _promoEnabled,
                        onChanged: _busy
                            ? null
                            : (v) => setState(() => _promoEnabled = v),
                      ),
                    ],
                  ),
                  Text(
                    'Limited-time offer on the customer feed. End it anytime from here.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_promoEnabled) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _promoPercent,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Discount (%)',
                        hintText: 'e.g. 15',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _promoCode,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Promo label (optional)',
                        hintText: 'Auto-generated if empty',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Free delivery'),
                      subtitle: const Text(
                        'Overrides delivery fee to free while promo is active',
                      ),
                      value: _promoFreeDelivery,
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _promoFreeDelivery = v),
                    ),
                  ],
                  if (_existingPromo?.isLive == true) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        'Live now: ${_existingPromo!.feedLabel}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _endPromoNow,
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('End promo now'),
                      ),
                    ),
                  ],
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
                  Row(
                    children: [
                      const MunchAccentAvatar(icon: Icons.eco_outlined, radius: 18),
                      const SizedBox(width: 10),
                      Text('Dietary flags', style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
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
                  Row(
                    children: [
                      const MunchAccentAvatar(icon: Icons.videocam_outlined, radius: 18),
                      const SizedBox(width: 10),
                      Text('Reel video', style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _file != null ? Icons.check_circle_outline : Icons.movie_creation_outlined,
                          size: 40,
                          color: _file != null
                              ? AppColors.success
                              : Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _file != null
                              ? 'New video selected'
                              : widget.isEditing
                                  ? 'Current video on feed'
                                  : 'Pick a vertical video',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        if (_file != null)
                          Text(
                            _file!.path.split(Platform.pathSeparator).last,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          )
                        else if (_currentMediaUrl != null && _currentMediaUrl!.trim().isNotEmpty)
                          Text(
                            'Tap below to replace the existing reel',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          )
                        else
                          Text(
                            '9:16 videos look best in the feed',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _pickMedia,
                          icon: const Icon(Icons.video_library_outlined),
                          label: Text(
                            _file != null
                                ? 'Change video'
                                : widget.isEditing
                                    ? 'Replace video'
                                    : 'Pick video',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: widget.isEditing ? 'Save changes' : 'Save dish',
            icon: Icons.check_rounded,
            isLoading: _busy,
            onTap: _busy ? null : _submit,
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
