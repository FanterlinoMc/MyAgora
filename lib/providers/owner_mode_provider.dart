import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether a store owner has switched the shell into "My business".
///
/// Read by both shells (`navigation_bar.dart` under 900, `tab.dart` from 900
/// up): while it is true *and* `onboardingStateProvider` is
/// `AppOnboardingStep.completedStoreOwner`, they draw the owner navigation
/// (Page · What you offer · Orders · Posts & chat · Insights, plus "Back to
/// browsing") instead of the shopper's. For anyone who is not an owner the
/// value is ignored, so a stale `true` after sign-out shows nothing.
///
/// Session-only on purpose: every launch opens on the shopper's navigation,
/// the way the prototype's owner space is entered deliberately.
///
/// Enter: `ref.read(ownerModeProvider.notifier).state = true;`
/// Leave: `ref.read(ownerModeProvider.notifier).state = false;`
final ownerModeProvider = StateProvider<bool>((ref) => false);
