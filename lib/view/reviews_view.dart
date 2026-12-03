import 'package:flutter/material.dart';

import '../App_dependencies.dart';
import '../model/review.dart';
import '../repository/review_reader.dart';
import 'shoply_components.dart';
import 'shoply_screen.dart';

class ReviewsView extends StatefulWidget {
  const ReviewsView({
    super.key,
    required this.productId,
    this.orderId,
    this.onBack,
  });

  final String productId;

  /// Delivered order that contains the product. When null, the view looks it
  /// up from the customer's orders when "Write Review" is tapped.
  final String? orderId;
  final VoidCallback? onBack;

  @override
  State<ReviewsView> createState() => _ReviewsViewState();
}

class _ReviewsViewState extends State<ReviewsView> {
  final _reader = ReviewReader();
  late Stream<List<Review>> _stream;
  AppDependencies? _deps;

  @override
  void initState() {
    super.initState();
    _stream = _reader.watch(widget.productId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _deps ??= AppScope.of(context);
  }

  void _retry() {
    setState(() {
      _stream = _reader.watch(widget.productId);
    });
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<String?> _findOrderId() async {
    final orders = await _deps!.orders.myOrders().first;
    for (final order in orders) {
      if (order.status == 'delivered' &&
          order.productIds.contains(widget.productId)) {
        return order.id;
      }
    }
    return null;
  }

  Future<void> _writeReview() async {
    final deps = _deps;
    if (deps == null) return;
    if (deps.auth.currentUser == null) {
      _snack('Sign in to write a review.');
      return;
    }
    try {
      final orderId = widget.orderId ?? await _findOrderId();
      if (orderId == null) {
        _snack('You can review this product after your order is delivered.');
        return;
      }
      if (!mounted) return;
      final result = await showDialog<(int, String)>(
        context: context,
        builder: (_) => const _WriteReviewDialog(),
      );
      if (result == null) return;
      await deps.reviews.submitReview(
        productId: widget.productId,
        orderId: orderId,
        rating: result.$1,
        text: result.$2,
      );
      _snack('Thanks for your review!');
    } catch (error) {
      _snack(errorText(error));
    }
  }

  @override
  Widget build(BuildContext context) => ShoplyScreen(
    title: 'Reviews',
    onBack: widget.onBack,
    bottom: ShoplyPrimaryButton(
      label: 'Write Review',
      onPressed: _writeReview,
    ),
    child: StreamBuilder<List<Review>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ShoplyMessage(
            icon: Icons.error_outline,
            title: 'Could not load reviews',
            message: errorText(snapshot.error!),
            actionLabel: 'Retry',
            onAction: _retry,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final reviews = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
          children: [
            _RatingSummary(reviews: reviews),
            const SizedBox(height: 16),
            if (reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Center(
                  child: Text(
                    'No reviews yet. Be the first to review!',
                    style: TextStyle(color: shoplyMuted, fontSize: 13),
                  ),
                ),
              ),
            for (final review in reviews) _ReviewCard(review: review),
          ],
        );
      },
    ),
  );
}

class _RatingSummary extends StatelessWidget {
  const _RatingSummary({required this.reviews});

  final List<Review> reviews;

  @override
  Widget build(BuildContext context) {
    final count = reviews.length;
    final average = count == 0
        ? 0.0
        : reviews.fold<int>(0, (sum, r) => sum + r.rating) / count;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: shoplyCardDecoration(),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                average.toStringAsFixed(1),
                style: const TextStyle(
                  color: shoplyInk,
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                ),
              ),
              _Stars(rating: average.round(), size: 15),
              const SizedBox(height: 4),
              Text(
                '($count reviews)',
                style: const TextStyle(color: shoplyMuted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              children: [
                for (var star = 5; star >= 1; star--)
                  _DistributionRow(
                    star: star,
                    fraction: count == 0
                        ? 0
                        : reviews.where((r) => r.rating == star).length /
                              count,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DistributionRow extends StatelessWidget {
  const _DistributionRow({required this.star, required this.fraction});

  final int star;
  final double fraction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2.5),
    child: Row(
      children: [
        Text(
          '$star',
          style: const TextStyle(color: shoplyMuted, fontSize: 11),
        ),
        const SizedBox(width: 3),
        const Icon(Icons.star_rounded, size: 12, color: Color(0xFFFFB020)),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: shoplyBorder,
              color: shoplyPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 32,
          child: Text(
            '${(fraction * 100).round()}%',
            textAlign: TextAlign.right,
            style: const TextStyle(color: shoplyMuted, fontSize: 10),
          ),
        ),
      ],
    ),
  );
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final name = review.userName.trim();
    final date = review.createdAt;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: shoplyCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: shoplyPrimarySoft,
                child: Text(
                  name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  style: const TextStyle(
                    color: shoplyPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Shoply customer' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: shoplyInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (date != null)
                      Text(
                        formatDate(date),
                        style: const TextStyle(
                          color: shoplyMuted,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              _Stars(rating: review.rating, size: 14),
            ],
          ),
          if (review.text.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              review.text,
              style: const TextStyle(
                color: shoplyInk,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.rating, required this.size});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: const Color(0xFFFFB020),
        ),
    ],
  );
}

class _WriteReviewDialog extends StatefulWidget {
  const _WriteReviewDialog();

  @override
  State<_WriteReviewDialog> createState() => _WriteReviewDialogState();
}

class _WriteReviewDialogState extends State<_WriteReviewDialog> {
  final _text = TextEditingController();
  int _rating = 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Colors.white,
    title: const Text('Write a review'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i star${i == 1 ? '' : 's'}',
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() {
                  _rating = i;
                }),
                icon: Icon(
                  i <= _rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: const Color(0xFFFFB020),
                  size: 30,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _text,
          maxLines: 4,
          maxLength: 500,
          decoration: const InputDecoration(
            hintText: 'Share your experience (optional)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _rating == 0
            ? null
            : () => Navigator.of(context).pop((_rating, _text.text.trim())),
        child: const Text('Submit'),
      ),
    ],
  );
}
