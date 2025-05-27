import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/text-styles.dart';
import '../../helpers/change_notifiiers.dart';

class More extends StatelessWidget {
  const More({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: CustomScrollView(
        slivers: [
          // ClowdSliverAppBar(
          // title: const Text(
          // "Categories",
          // style: TextStyle(color: Colors.white),
          // ),
          // ),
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
  const MoreColumn({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final router = ref.read(cacheState);
      return Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Active Life
          _buildMenuItem(
            icon: Icons.local_activity_outlined,
            iconColor: Colors.brown,
            title: "Active Life",
            onTap: () {
              router.chanageRandomString("Active Life");
              router.routeSates();
              context.push('/Privacy');
            },
          ),
          // Art & Entertainment
          _buildMenuItem(
            icon: Icons.music_note,
            iconColor: Colors.red,
            title: "Art & Entertainment",
            onTap: () {
              router.chanageRandomString("Art & Entertainment");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Beauty & Spas
          _buildMenuItem(
            icon: Icons.brush_outlined,
            iconColor: Colors.purple,
            title: "Beauty & Spas",
            onTap: () {
              router.chanageRandomString("Beauty & Spas");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Cinema
          _buildMenuItem(
            icon: Icons.local_movies_outlined,
            iconColor: Colors.black,
            title: "Cinema",
            onTap: () {
              router.chanageRandomString("Cinema");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Event Planning & Services
          _buildMenuItem(
            icon: Icons.event,
            iconColor: Colors.blue,
            title: "Event Planning & Services",
            onTap: () {
              router.chanageRandomString("Event Planning & Services");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Restaurant
          _buildMenuItem(
            icon: Icons.restaurant_menu_outlined,
            iconColor: Colors.orange,
            title: "Restaurant",
            onTap: () {
              router.chanageRandomString("Restaurant");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Fashion
          _buildMenuItem(
            icon: Icons.checkroom_sharp,
            iconColor: Colors.green,
            title: "Fashion",
            onTap: () {
              router.chanageRandomString("Fashion");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Health & Medical
          _buildMenuItem(
            icon: Icons.local_hospital_outlined,
            iconColor: Colors.blueGrey,
            title: "Health & Medical",
            onTap: () {
              router.chanageRandomString("Health & Medical");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Home Repair & Services
          _buildMenuItem(
            icon: Icons.home_repair_service_outlined,
            iconColor: Colors.cyanAccent,
            title: "Home Repair & Services",
            onTap: () {
              router.chanageRandomString("Home Repair & Services");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Hotel & Travel
          _buildMenuItem(
            icon: Icons.hotel_outlined,
            iconColor: Colors.teal,
            title: "Hotel & Travel",
            onTap: () {
              router.chanageRandomString("Hotel & Travel");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Local Flavor
          _buildMenuItem(
            icon: Icons.local_cafe_outlined,
            iconColor: Colors.yellow,
            title: "Local Flavor",
            onTap: () {
              router.chanageRandomString("Local Flavor");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Pets
          _buildMenuItem(
            icon: Icons.pets_outlined,
            iconColor: Colors.tealAccent,
            title: "Pets",
            onTap: () {
              router.chanageRandomString("Pets");
              router.routeSates();
              context.push('/Categories');
            },
          ),
          // Tech Stores
          _buildMenuItem(
            icon: Icons.phone_android_sharp,
            iconColor: Colors.indigoAccent,
            title: "Tech Stores",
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
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: iconColor),
        title: Text(title, style: headingSmall),
        onTap: onTap,
      ),
    );
  }
}
