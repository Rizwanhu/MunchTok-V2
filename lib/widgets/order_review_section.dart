import 'package:flutter/material.dart';

import '../models/order.dart';
import '../models/order_item.dart';
import '../services/reviews_service.dart';

class OrderReviewSection extends StatefulWidget {
  const OrderReviewSection({
    super.key,
    required this.order,
    required this.items,
    required this.customerId,
  });

  final Order order;
  final List<OrderItem> items;
  final String customerId;

  @override
  State<OrderReviewSection> createState() => _OrderReviewSectionState();
}

class _OrderReviewSectionState extends State<OrderReviewSection> {
  int _stars = 5;
  final _commentController = TextEditingController();
  bool _loading = true;
  bool _submitting = false;
  ReviewRecord? _existing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final review = await ReviewsService.instance.fetchReviewForOrder(
      orderId: widget.order.id,
      customerId: widget.customerId,
    );
    if (!mounted) return;
    if (review != null) {
      _stars = review.rating.clamp(1, 5);
      _commentController.text = review.comment ?? '';
    }
    setState(() {
      _existing = review;
      _loading = false;
    });
  }

  Future<void> _submit() async {
    if (widget.items.isEmpty) return;

    setState(() => _submitting = true);
    try {
      await ReviewsService.instance.submitReview(
        orderId: widget.order.id,
        dishId: widget.items.first.dishId,
        customerId: widget.customerId,
        rating: _stars,
        comment: _commentController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanks for your review!')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit review: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_existing != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your review', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (i) {
              return Icon(
                i < _existing!.rating ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 28,
              );
            }),
          ),
          if (_existing!.comment != null && _existing!.comment!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_existing!.comment!),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Rate this order', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: List.generate(5, (i) {
            final filled = i < _stars;
            return IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              onPressed: () => setState(() => _stars = i + 1),
              icon: Icon(
                filled ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 36,
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _commentController,
          decoration: const InputDecoration(
            labelText: 'Write a review (optional)',
            border: OutlineInputBorder(),
          ),
          minLines: 2,
          maxLines: 4,
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Submit review'),
          ),
        ),
      ],
    );
  }
}
