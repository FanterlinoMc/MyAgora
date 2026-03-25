import 'package:myagoraz/providers/auth_provider.dart';
import 'package:myagoraz/providers/auth_user_state.dart';
import 'package:myagoraz/services/supabase/supabase_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/review.dart';
import '../../l10n/app_localizations.dart';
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
    final authState = ref.watch(authUserStateProvider);
    final isStoreOwner = authState.valueOrNull?.profile?.role == 'store_owner';
    final l = AppLocalizations.of(context)!;

    if (isStoreOwner) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.info_outline,
                size: 36,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                l.storeOwnersCannotWriteReviews,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l.close),
              ),
            ],
          ),
        ),
      );
    }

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
                      child: Text(l.back)),
                const Spacer(),
                ElevatedButton(
                    onPressed: _submitting ? null : _next,
                    child: _submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(step < 3 ? l.next : l.submitReview))
              ])
            ]),
          ),
        );
      }),
    );
  }

  Widget _starStep() {
    return Column(children: [
      Text(AppLocalizations.of(context)!.rateYourExperience,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
      Text(AppLocalizations.of(context)!.writeReview,
          style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      TextField(
          controller: _controller,
          maxLines: 6,
          decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: AppLocalizations.of(context)!.shareDetails)),
      const SizedBox(height: 6),
      Align(alignment: Alignment.centerRight, child: Text('$_currentLen/500'))
    ]);
  }

  Widget _previewStep() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(AppLocalizations.of(context)!.preview,
          style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Row(children: [
        Icon(Icons.star, color: Colors.amber),
        const SizedBox(width: 6),
        Text('$rating')
      ]),
      const SizedBox(height: 8),
      Text(_controller.text.isEmpty
          ? AppLocalizations.of(context)!.noText
          : _controller.text)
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
    final authState = ref.read(authUserStateProvider);
    if (authState.valueOrNull?.profile?.role == 'store_owner') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(AppLocalizations.of(context)!.storeOwnersCannotWriteReviews)),
      );
      return;
    }

    final userId = ref.read(currentUserIdProvider);
    final user = SupabaseClientManager().user;
    if (userId == null || user == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context)!.pleaseSignInToSubmitReview)));
      return;
    }
    setState(() => _submitting = true);
    final review = Review(
      id: '',
      storeId: widget.storeId,
      userId: userId,
      rating: rating,
      text: _controller.text.trim(),
      displayName:
          user.userMetadata?['full_name'] ?? AppLocalizations.of(context)!.user,
      photoUrl: user.userMetadata?['avatar_url'],
      deviceId: defaultTargetPlatform.toString(),
    );
    try {
      await ref.read(reviewActionProvider.notifier).submitReview(review);
      // Rankings are automatically updated via Cloud Functions
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.reviewSubmitted)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(AppLocalizations.of(context)!.failedToSubmitReviewMessage('$e')),
        ),
      );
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
