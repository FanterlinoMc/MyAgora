import 'package:flutter/material.dart';

import 'User/you_page.dart';

/// The legacy `/More` destination.
///
/// This used to return `DiscoverPage()`, which was right when the live ranking
/// lived behind a "More" tab. Under the four-tab shell (Ranked · Feed · Near
/// me · You) Ranked is a destination of its own, and the spec replaces this
/// surface with screen 2g: "You — final, replaces Agora Hub + Discover menu".
///
/// Kept as a thin alias so the `/More` route and any saved link still land
/// somewhere true rather than on a second copy of Ranked. New code should use
/// [YouPage] directly.
class More extends StatelessWidget {
  const More({super.key});

  @override
  Widget build(BuildContext context) => const YouPage();
}
