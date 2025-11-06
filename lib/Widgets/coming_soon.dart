import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/localization_helper.dart';
import 'button.dart';
import 'text_styles.dart';

class ComingSoon extends ConsumerWidget {
  const ComingSoon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(ref.l((localizations) => localizations.comingSoon)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.construction,
              size: 100,
              color: cs.tertiary,
            ),
            const SizedBox(height: 24),
            Text(
              ref.l((localizations) => localizations.comingSoon),
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              ref.l((localizations) => localizations.weAreWorkingHard),
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.primary.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 48,
                    color: cs.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    ref.l((localizations) => localizations.stayTuned),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: cs.primary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Exption extends ConsumerWidget {
  final String erorr;
  const Exption({
    super.key,
    required this.erorr,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AlertDialog(
      backgroundColor: cs.primary,
      title: Text(
        ref.l((localizations) => localizations.somethingWentWrong),
        style: TextStyle(color: cs.onPrimary, fontWeight: FontWeight.bold),
      ),
      content: Text(
        erorr,
        style: TextStyle(color: cs.onPrimary),
      ),
    );
  }
}

///?PostOption//////////////////////////////////////////////
class PostOption extends ConsumerStatefulWidget {
  final String storeId;
  const PostOption({
    super.key,
    required this.storeId,
  });

  @override
  ConsumerState<PostOption> createState() => _PostOptionState();
}

// final TextEditingController numberController = TextEditingController();

class _PostOptionState extends ConsumerState<PostOption> {
  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      //  final order = ref.read(orderNotifer);
      // final isUser = ref.read(orderNotifer);
      final theme = Theme.of(context);
      final cs = theme.colorScheme;
      return Dialog(
        backgroundColor: theme.cardColor,
        // title: Text(
        //   'Enter your Phone number',
        //   style: TextStyle(color: Colors.white),
        // ),
        child: SizedBox(
          width: 400,
          height: 400,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(
                ref.l((localizations) => localizations.editPost),
                style: headingMedium.copyWith(color: cs.primary),
              ),
              Text(
                ref.l((localizations) => localizations.savePost),
                style: headingMedium.copyWith(color: cs.primary),
              ),
              Text(
                ref.l((localizations) => localizations.deletePost),
                style: headingMedium.copyWith(color: cs.primary),
              ),
              CloudButton(
                  isPrimary: false,
                  name: ref.l((localizations) => localizations.done),
                  onPressed: () {
                    //context.push('/');
                    //  order.saveOrder(widget.storeId);
                    Navigator.pop(context);
                  })
            ],
          ),
        ),
      );
    });
  }
}

// Maintaining for backwards compatibility
class ClowdSliverAppBar extends StatelessWidget {
  final Widget? title;

  ClowdSliverAppBar({super.key, this.title});

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      title: title,
      pinned: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      foregroundColor: Colors.white,
    );
  }

  // Maintain snackbar functionality
  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  void showSnackBar({required String message, int duration = 5}) {
    scaffoldMessengerKey.currentState?.removeCurrentSnackBar();
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: duration),
      ),
    );
  }
}
