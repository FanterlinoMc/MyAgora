import 'package:clowdstores/Widgets/card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/responsive.dart';

class More extends ConsumerWidget {
  const More({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      extendBodyBehindAppBar: true,
      body: CustomScrollView(
        slivers: [
          AdaptiveSliverAppBar(
            title: Text(ref.l((localizations) => localizations.more)),
          ),
          SliverList(
            delegate: SliverChildListDelegate(
              [
                const MoreColumn(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MoreColumn extends ConsumerWidget {
  const MoreColumn({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.read(cacheState.notifier);
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildMenuItem(
          context: context,
          icon: Icons.local_activity_outlined,
          iconColor: Theme.of(context).colorScheme.tertiary,
          title: ref.l((l) => l.activeLife),
          onTap: () {
            router.chanageRandomString('Active Life');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.music_note,
          iconColor: Theme.of(context).colorScheme.error,
          title: ref.l((l) => l.artEntertainment),
          onTap: () {
            router.chanageRandomString('Art & Entertainment');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.brush_outlined,
          iconColor: Theme.of(context).colorScheme.primary,
          title: ref.l((l) => l.beautySpas),
          onTap: () {
            router.chanageRandomString('Beauty & Spas');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.local_movies_outlined,
          iconColor: Theme.of(context).colorScheme.onSurface,
          title: ref.l((l) => l.cinema),
          onTap: () {
            router.chanageRandomString('Cinema');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.event,
          iconColor: Theme.of(context).colorScheme.primary,
          title: ref.l((l) => l.eventPlanning),
          onTap: () {
            router.chanageRandomString('Event Planning & Services');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.restaurant_menu_outlined,
          iconColor: Theme.of(context).colorScheme.tertiary,
          title: ref.l((l) => l.restaurant),
          onTap: () {
            router.chanageRandomString('Restaurant');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.checkroom_outlined,
          iconColor: Colors.pink,
          title: ref.l((l) => l.fashion),
          onTap: () {
            router.chanageRandomString('Fashion');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.local_hospital_outlined,
          iconColor: Colors.blueGrey,
          title: ref.l((l) => l.healthMedical),
          onTap: () {
            router.chanageRandomString('Health & Medical');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.home_repair_service_outlined,
          iconColor: Colors.cyanAccent,
          title: ref.l((l) => l.homeRepair),
          onTap: () {
            router.chanageRandomString('Home Repair & Services');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.hotel_outlined,
          iconColor: Colors.teal,
          title: ref.l((l) => l.hotelTravel),
          onTap: () {
            router.chanageRandomString('Hotel & Travel');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.local_cafe_outlined,
          iconColor: Colors.yellow,
          title: ref.l((l) => l.localFlavor),
          onTap: () {
            router.chanageRandomString('Local Flavor');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.pets_outlined,
          iconColor: Colors.tealAccent,
          title: ref.l((l) => l.pets),
          onTap: () {
            router.chanageRandomString('Pets');
            router.routeSates();
            context.push('/Categories');
          },
        ),
        _buildMenuItem(
          context: context,
          icon: Icons.phone_android_sharp,
          iconColor: Colors.indigoAccent,
          title: ref.l((l) => l.techStores),
          onTap: () {
            router.chanageRandomString('Tech Stores');
            router.routeSates();
            context.push('/Categories');
          },
        ),
      ],
    );
  }

  Widget _buildMenuItem({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: ResponsiveHelper.responsivePadding(context, small: 2, large: 10),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: CloudCard(
          // height: ResponsiveHelper.responsiveValue(context, 60, 70),
          // width: double.infinity,
          // outlined: true,
          child: ListTile(
            leading: Icon(icon, color: iconColor),
            title: Text(title,
                style: headingSmall.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: ResponsiveHelper.fontSize(context, 14, 20))),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}
