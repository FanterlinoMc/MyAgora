import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../Widgets/text_styles.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/responive.dart';

class InfoCloumn extends ConsumerWidget {
  final DocumentSnapshot? storeInfo;

  const InfoCloumn({
    super.key,
    this.storeInfo,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = Uri(
      scheme: 'https',
      host: storeInfo?['webAddress'],
    );
    return Padding(
      padding: const EdgeInsets.all(15.0),
      child: SizedBox(
        width:
            ResponsiveValue(context, defaultValue: 700.0, conditionalValues: [
          const Condition.smallerThan(name: TABLET, value: tW),
          const Condition.smallerThan(name: DESKTOP, value: mW),
        ]).value,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ref.l((localizations) => localizations.about),
                style: headingLarge),
            const SizedBox(height: 16),
            Text(storeInfo?['categories'] ?? '', style: bodyLarge),
            const SizedBox(height: 8),
            Text(storeInfo?['city'] ?? '', style: bodyLarge),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => launchUrl(url),
              child: Text(
                storeInfo?['webAddress'] ?? '',
                style: bodyLarge.copyWith(
                  color: Colors.blue,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
