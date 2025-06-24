import 'package:cache_manager/core/read_cache_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../Widgets/text-styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../l10n/app_localizations.dart';

const double kMaxWidth = 800.0;

class OpeningView extends StatefulWidget {
  final VoidCallback? onLoginSuccess;

  const OpeningView({
    super.key,
    this.onLoginSuccess,
  });

  @override
  State<OpeningView> createState() => _OpeningViewState();
}

class _OpeningViewState extends State<OpeningView> {
  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations(''); // Default to Arabic

    return Scaffold(
      backgroundColor: appBarColor,
      body: Consumer(builder: (context, ref, child) {
        final changeUserNotifer = ref.read(isChangeUserNotifer);

        return Column(
          children: [
            SizedBox(height: MediaQuery.of(context).size.height / 10.5),
            Center(
              child: Container(
                width: ResponsiveValue(context,
                    defaultValue: 400.0,
                    conditionalValues: [
                      const Condition.smallerThan(
                        name: TABLET,
                        value: 400.0,
                      ),
                      const Condition.smallerThan(
                        name: DESKTOP,
                        value: kMaxWidth,
                      ),
                    ]).value,
                decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(30)),
                padding: const EdgeInsets.symmetric(vertical: 50),
                child: Column(
                  children: [
                    Text(
                      textAlign: TextAlign.center,
                      localizations.welcomeTitle,
                      style: headingLarge.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 10.0),
                    Text(
                      textAlign: TextAlign.center,
                      localizations.welcomeSubtitle1,
                      style: bodyLarge.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 10.0),
                    Text(
                      textAlign: TextAlign.center,
                      localizations.welcomeSubtitle2,
                      style: bodyLarge.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            Column(
              children: [
                SizedBox(height: MediaQuery.of(context).size.height / 10.5),
                Container(
                  width: MediaQuery.of(context).size.width / 2.9,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10.0),
                    color: Colors.white,
                  ),
                  child: MaterialButton(
                    onPressed: () async {
                      await changeUserNotifer.chageUser(false);
                      await changeUserNotifer.changeUserid(
                        await ReadCache.getString(key: "uid"),
                      );

                      changeUserNotifer.saveChanageUser();

                      context.go('/');
                    },
                    child: Text(
                      localizations.storeOwnerButton,
                      style: buttonStyle.copyWith(
                        color: appBarColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).size.height / 50),
                Container(
                  width: MediaQuery.of(context).size.width / 3.2,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(
                      color: Colors.white,
                      width: 2.0,
                    ),
                  ),
                  child: MaterialButton(
                    onPressed: () async {
                      await changeUserNotifer.chageUser(true);
                      await changeUserNotifer.changeUserid(
                        await ReadCache.getString(key: "uid"),
                      );

                      changeUserNotifer.saveChanageUser();

                      context.go('/');
                    },
                    child: Text(
                      localizations.customerButton,
                      style: buttonStyle.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}
