import 'package:myagoraz/Models/review.dart';
import 'package:myagoraz/providers/review_providers.dart';
import 'package:myagoraz/providers/auth_user_state.dart';
import 'package:myagoraz/services/supabase/supabase_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';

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
    final authState = ref.watch(authUserStateProvider);
    final isStoreOwner = authState.valueOrNull?.profile?.role == 'store_owner';
    final l = AppLocalizations.of(context)!;

    if (isStoreOwner) {
      return Card(
        margin: const EdgeInsets.all(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.info_outline),
              const SizedBox(width: 12),
              Expanded(
                child: Text(l.storeOwnersCannotWriteReviews),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.writeReview,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Text(l.ratingLabel),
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
                      InputDecoration(labelText: l.reviewTitleOptional),
                  onSaved: (v) => _title = v),
              TextFormField(
                decoration: InputDecoration(labelText: l.reviewTextLabel),
                minLines: 2,
                maxLines: 6,
                validator: (v) => (v == null || v.trim().length < 5)
                    ? l.pleaseWriteAtLeastFiveCharacters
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
                        : Text(l.submitReview),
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
    final userId = SupabaseClientManager().userId;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.pleaseSignInToSubmitReview,
          ),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final review = Review(
        id: '',
        storeId: widget.storeId,
        userId: userId,
        rating: _rating,
        title: _title,
        text: _text,
        isVerified: false,
      );

      await ref.read(reviewActionProvider.notifier).submitReview(review);
      _formKey.currentState!.reset();
      setState(() => _rating = 5);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.reviewSubmitted),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.failedToSubmitReviewMessage('$e'),
          ),
        ),
      );
    } finally {
      setState(() => _submitting = false);
    }
  }
}
