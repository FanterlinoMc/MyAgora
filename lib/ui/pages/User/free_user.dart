import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/coming_soon.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Data/sign_In_google.dart';
import '../../../helpers/streams_providers.dart';
import '../welcome_page.dart';

class UserProfile extends StatelessWidget {
  const UserProfile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final googleUser = SignInWithGoogle();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      body: Consumer(builder: (context, ref, child) {
        final user = ref.watch(getUsers);

        return user.when(
          data: (DocumentSnapshot value) {
            if (!value.exists) return const OpeningView();

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(context, googleUser, ref, theme),
                SliverToBoxAdapter(
                  child: _buildProfileContent(context, value, theme),
                ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(),
          ),
          error: (_, __) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline,
                    size: 48, color: theme.colorScheme.error),
                const SizedBox(height: 16),
                Text(
                  "Please log in to continue",
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () => context.go("/"),
                  child: const Text("Log In"),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildAppBar(BuildContext context, SignInWithGoogle googleUser,
      WidgetRef ref, ThemeData theme) {
    return SliverAppBar(
      expandedHeight: 100,
      floating: false,
      pinned: true,
      stretch: true,
      backgroundColor: kIsWeb ? Colors.white : theme.primaryColor,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          'Profile',
          style: TextStyle(
            fontSize: kIsWeb ? 17 : 16,
            color: kIsWeb ? theme.primaryColor : Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.logout_outlined,
            color: kIsWeb ? theme.primaryColor : Colors.white,
          ),
          tooltip: 'Logout',
          onPressed: () {
            googleUser.signOut();
            context.go("/");
            ref.refresh(authStateStraem);
          },
        ),
      ],
    );
  }

  Widget _buildProfileContent(
      BuildContext context, DocumentSnapshot value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          _buildProfileHeader(value, theme),
          const SizedBox(height: 20),
          _buildActionButtons(context),
          const SizedBox(height: 20),
          _buildActivitySection(context, theme),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(DocumentSnapshot value, ThemeData theme) {
    return Column(
      children: [
        Hero(
          tag: 'profile-image',
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: ExtendedImage.network(
                value["photoUrl"],
                fit: BoxFit.cover,
                cache: true,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          value["userName"],
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value["email"],
          style: theme.textTheme.bodyLarge?.copyWith(
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      //shrinkWrap: true,

      //physics: const NeverScrollableScrollPhysics(),
      // crossAxisCount: 2,
      // mainAxisSpacing: 12,
      // crossAxisSpacing: 16,
      // childAspectRatio: 1.5,
      children: [
        _ActionButton(
          icon: Icons.favorite_outline,
          label: 'Favorites',
          color: Colors.red,
          onTap: () => _showComingSoon(context),
        ),
        _ActionButton(
          icon: Icons.shopping_bag_outlined,
          label: 'Orders',
          color: Colors.indigo,
          onTap: () => _showComingSoon(context),
        ),
        _ActionButton(
          icon: Icons.shopping_cart_outlined,
          label: 'Cart',
          color: Colors.orange,
          onTap: () => context.push("/CartPage"),
        ),
        _ActionButton(
          icon: Icons.chat_bubble_outline,
          label: 'Chats',
          color: Colors.blue,
          onTap: () => context.go("/ChatList"),
        ),
      ],
    );
  }

  void _showComingSoon(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const ComingSoon(),
    );
  }

  Widget _buildActivitySection(BuildContext context, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Activity',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'No recent activity',
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          
        ),
      ),
    );
  }
}
