import 'package:Myagoraz/Models/review.dart';
import 'package:Myagoraz/providers/review_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ReviewForm extends ConsumerStatefulWidget {
  final String storeId;
  final String? currentUserId;
  const ReviewForm({required this.storeId, this.currentUserId, super.key});

  @override
  ConsumerState<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends ConsumerState<ReviewForm> {
  final _formKey = GlobalKey<FormState>();
  int _rating = 5;
  String? _title;
  String _text = '';

  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Write a review',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(children: [
                const Text('Rating:'),
                const SizedBox(width: 8),
                DropdownButton<int>(
                    value: _rating,
                    items: List.generate(5, (i) => i + 1)
                        .map((v) =>
                            DropdownMenuItem(value: v, child: Text('$v')))
                        .toList(),
                    onChanged: (v) => setState(() => _rating = v ?? 5)),
              ]),
              TextFormField(
                  decoration:
                      const InputDecoration(labelText: 'Title (optional)'),
                  onSaved: (v) => _title = v),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Review'),
                minLines: 2,
                maxLines: 6,
                validator: (v) => (v == null || v.trim().length < 5)
                    ? 'Please write at least 5 characters'
                    : null,
                onSaved: (v) => _text = v?.trim() ?? '',
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Submit Review'),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Future _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to submit a review')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final review = Review(
        id: '',
        storeId: widget.storeId,
        userId: user.uid,
        rating: _rating,
        title: _title,
        text: _text,
        isVerified: false,
      );
      await ref.read(reviewActionProvider.notifier).submitReview(review);
      _formKey.currentState!.reset();
      setState(() => _rating = 5);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Review submitted')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to submit review: $e')));
    } finally {
      setState(() => _submitting = false);
    }
  }
}
