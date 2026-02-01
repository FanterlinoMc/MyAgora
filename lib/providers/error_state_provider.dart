import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../helpers/error_action_mapper.dart';
import '../l10n/app_localizations.dart';
import 'language_provider.dart';

/// Represents a global UI error that needs attention
class GlobalError {
  final Object error;
  final StackTrace? stackTrace;
  final String timestamp;

  GlobalError({
    required this.error,
    this.stackTrace,
  }) : timestamp = DateTime.now().toIso8601String();
}

/// A provider that keeps track of the last reported error.
/// This can be used by a listener in the App shell to show snackbars.
class GlobalErrorNotifier extends StateNotifier<GlobalError?> {
  GlobalErrorNotifier() : super(null);

  void reportError(Object error, [StackTrace? stackTrace]) {
    state = GlobalError(error: error, stackTrace: stackTrace);
  }

  void clearError() {
    state = null;
  }
}

final globalErrorProvider =
    StateNotifierProvider<GlobalErrorNotifier, GlobalError?>((ref) {
  return GlobalErrorNotifier();
});

/// A provider that specifically maps the current global error to actions.
final globalErrorActionsProvider = Provider<List<ErrorAction>?>((ref) {
  final globalError = ref.watch(globalErrorProvider);
  if (globalError == null) return null;

  final currentLanguage = ref.watch(currentLanguageProvider);
  final localizations = AppLocalizations(currentLanguage);

  // This can be used to expose actions to a global snackbar or overlay
  return ErrorActionMapper.getActionsWithLocalizations(
    error: globalError.error,
    localizations: localizations,
  );
});
