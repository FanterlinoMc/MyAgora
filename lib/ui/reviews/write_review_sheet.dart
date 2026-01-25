import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/review.dart';
import '../../providers/review_providers.dart';

class WriteReviewSheet extends ConsumerStatefulWidget {
  final String storeId;
  const WriteReviewSheet({super.key, required this.storeId});

  @override
  ConsumerState<WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends ConsumerState<WriteReviewSheet> {
  int step = 1;
  int rating = 5;
  final TextEditingController _controller = TextEditingController();
  bool _submitting = false;
  int _currentLen = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(
        () => setState(() => _currentLen = _controller.text.length));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: KeyboardVisibilityBuilder(builder: (context, isKeyboardVisible) {
        return SingleChildScrollView(
          padding: EdgeInsets.only(
              bottom: isKeyboardVisible
                  ? MediaQuery.of(context).viewInsets.bottom
                  : 0),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (step == 1) _starStep(),
              if (step == 2) _textStep(),
              if (step == 3) _previewStep(),
              const SizedBox(height: 12),
              Row(children: [
                if (step > 1)
                  ElevatedButton(
                      onPressed: () => setState(() => step--),
                      child: const Text('Back')),
                const Spacer(),
                ElevatedButton(
                    onPressed: _submitting ? null : _next,
                    child: _submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(step < 3 ? 'Next' : 'Submit'))
              ])
            ]),
          ),
        );
      }),
    );
  }

  Widget _starStep() {
    return Column(children: [
      const Text('Rate your experience',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      const SizedBox(height: 12),
      Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) {
            final s = i + 1;
            return IconButton(
                icon: Icon(s <= rating ? Icons.star : Icons.star_border,
                    color: Colors.amber),
                onPressed: () => setState(() => rating = s));
          }))
    ]);
  }

  Widget _textStep() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Write a review',
          style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      TextField(
          controller: _controller,
          maxLines: 6,
          decoration: const InputDecoration(
              border: OutlineInputBorder(), hintText: 'Share details...')),
      const SizedBox(height: 6),
      Align(alignment: Alignment.centerRight, child: Text('$_currentLen/500'))
    ]);
  }

  Widget _previewStep() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Preview', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Row(children: [
        Icon(Icons.star, color: Colors.amber),
        const SizedBox(width: 6),
        Text('$rating')
      ]),
      const SizedBox(height: 8),
      Text(_controller.text.isEmpty ? 'No text' : _controller.text)
    ]);
  }

  void _next() {
    if (step < 3) {
      setState(() => step++);
      return;
    }

    // Submit review
    _submitReview();
  }

  Future<void> _submitReview() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('You must be signed in to submit a review')));
      return;
    }
    setState(() => _submitting = true);
    final review = Review(
      id: '',
      storeId: widget.storeId,
      userId: user.uid,
      rating: rating,
      text: _controller.text.trim(),
      displayName: user.displayName,
      photoUrl: user.photoURL,
      deviceId: defaultTargetPlatform.toString(),
    );
    try {
      await ref.read(reviewActionProvider.notifier).submitReview(review);
      // Rankings are automatically updated via Cloud Functions
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Review submitted')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to submit review: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(() {});
    _controller.dispose();
    super.dispose();
  }
}
