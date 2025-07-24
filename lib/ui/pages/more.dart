import 'package:clowdstores/Widgets/card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/text-styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/responsive.dart';
import '../../l10n/app_localizations.dart';

class More extends StatelessWidget {
  const More({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: CustomScrollView(
        slivers: [
          AdaptiveSliverAppBar(
            title: Text(
              AppLocalizations('ar').more,
            ),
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

class MoreColumn extends StatelessWidget {
  const MoreColumn({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations('ar');

    return Consumer(builder: (context, ref, _) {
      final router = ref.read(cacheState.notifier);
      return Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Active Life
          _buildMenuItem(
            context: context,
            icon: Icons.local_activity_outlined,
            iconColor: Colors.brown,
            title: localizations.activeLife,
            onTap: () {
              router.chanageRandomString("Active Life");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Art & Entertainment
          _buildMenuItem(
            context: context,
            icon: Icons.music_note,
            iconColor: Colors.red,
            title: localizations.artEntertainment,
            onTap: () {
              router.chanageRandomString("Art & Entertainment");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Beauty & Spas
          _buildMenuItem(
            context: context,
            icon: Icons.brush_outlined,
            iconColor: Colors.purple,
            title: localizations.beautySpas,
            onTap: () {
              router.chanageRandomString("Beauty & Spas");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Cinema
          _buildMenuItem(
            context: context,
            icon: Icons.local_movies_outlined,
            iconColor: Colors.black,
            title: localizations.cinema,
            onTap: () {
              router.chanageRandomString("Cinema");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Event Planning & Services
          _buildMenuItem(
            context: context,
            icon: Icons.event,
            iconColor: Colors.blue,
            title: localizations.eventPlanning,
            onTap: () {
              router.chanageRandomString("Event Planning & Services");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Restaurant
          _buildMenuItem(
            context: context,
            icon: Icons.restaurant_menu_outlined,
            iconColor: Colors.orange,
            title: localizations.restaurant,
            onTap: () {
              router.chanageRandomString("Restaurant");
              router.routeSates();
              context.push('/Categories');
            },
          ),

          // Fashion
          _buildMenuItem(
            context: context,
            icon: Icons.checkroom_outlined,
            iconColor: Colors.pink,
            title: localizations.fashion,
            onTap: () {
              router.chanageRandomString("Fashion");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Health & Medical
          _buildMenuItem(
            context: context,
            icon: Icons.local_hospital_outlined,
            iconColor: Colors.blueGrey,
            title: localizations.healthMedical,
            onTap: () {
              router.chanageRandomString("Health & Medical");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Home Repair & Services
          _buildMenuItem(
            context: context,
            icon: Icons.home_repair_service_outlined,
            iconColor: Colors.cyanAccent,
            title: localizations.homeRepair,
            onTap: () {
              router.chanageRandomString("Home Repair & Services");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Hotel & Travel
          _buildMenuItem(
            context: context,
            icon: Icons.hotel_outlined,
            iconColor: Colors.teal,
            title: localizations.hotelTravel,
            onTap: () {
              router.chanageRandomString("Hotel & Travel");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Local Flavor
          _buildMenuItem(
            context: context,
            icon: Icons.local_cafe_outlined,
            iconColor: Colors.yellow,
            title: localizations.localFlavor,
            onTap: () {
              router.chanageRandomString("Local Flavor");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Pets
          _buildMenuItem(
            context: context,
            icon: Icons.pets_outlined,
            iconColor: Colors.tealAccent,
            title: localizations.pets,
            onTap: () {
              router.chanageRandomString("Pets");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Tech Stores
          _buildMenuItem(
            context: context,
            icon: Icons.phone_android_sharp,
            iconColor: Colors.indigoAccent,
            title: localizations.techStores,
            onTap: () {
              router.chanageRandomString("Tech Stores");
              router.routeSates();
              context.push('/Categories');
            },
          ),
        ],
      );
    });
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
        padding: const EdgeInsets.all(16.0),
        child: CloudCard(
          // height: ResponsiveHelper.responsiveValue(context, 60, 70),
          // width: double.infinity,
          // outlined: true,
          child: ListTile(
            leading: Icon(icon, color: iconColor),
            title: Text(title,
                style: headingSmallAr.copyWith(
                    fontSize: ResponsiveHelper.fontSize(context, 14, 20))),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}
