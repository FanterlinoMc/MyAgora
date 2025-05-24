import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import 'product_Row_View.dart';
import 'product_TextView.dart';

class ProfileView extends StatelessWidget {
  final String? storeIdProfile;

  const ProfileView({super.key, this.storeIdProfile});

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final store = ref.watch(getStoreView);
      final clowdlink = ref.read(clowdLink);

      return store.when(
        data: (value) => _ProfileContent(
          storeData: value,
          clowdlink: clowdlink,
        ),
        loading: () => const _LoadingProfile(),
        error: (_, __) => const _ErrorProfile(),
      );
    });
  }
}

class _ProfileContent extends StatelessWidget {
  final QuerySnapshot storeData;
  final dynamic clowdlink;

  const _ProfileContent({
    required this.storeData,
    required this.clowdlink,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width <= 600;
    final isDesktop = size.width > 1200;

    return Scaffold(
      extendBodyBehindAppBar: true,
      // appBar: AppBar(
      // backgroundColor: Colors.transparent,
      // elevation: 0,
      // ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeroImage(size, isSmallScreen),
              Container(
                constraints: BoxConstraints(
                  maxWidth: isDesktop ? 500 : 500,
                ),
                padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextProRowView(
                      searchInfo:
                          storeData.docs[0].data() as Map<String, dynamic>,
                    ),
                    SizedBox(height: isSmallScreen ? 16 : 24),
                    const ProductRowView(),
                    SizedBox(height: isSmallScreen ? 16 : 24),
                    _buildAboutSection(context, isSmallScreen),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton:
          !kIsWeb && !isDesktop ? _buildShareButton(context) : null,
    );
  }

  Widget _buildHeroImage(Size size, bool isSmallScreen) {
    return SizedBox(
      height: isSmallScreen ? size.height * 0.1 : size.height * 0.5,
      width: isSmallScreen ? size.height * 0.4 : size.height * 0.5,
      child: Hero(
        tag: 'store-${storeData.docs[0]["photoUrl"]}',
        child: ExtendedImage.network(
          storeData.docs[0]["photoUrl"],
          fit: BoxFit.fitWidth,
          cache: true,
          shape: BoxShape.rectangle,
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(isSmallScreen ? 0 : 32),
          ),
        ),
      ),
    );
  }

  Widget _buildAboutSection(BuildContext context, bool isSmallScreen) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: theme.primaryColor,
                size: isSmallScreen ? 20 : 24,
              ),
              const SizedBox(width: 8),
              Text(
                "About",
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: isSmallScreen ? 18 : 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            context: context,
            icon: Icons.category_outlined,
            label: storeData.docs[0]["categories"],
            isSmallScreen: isSmallScreen,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            context: context,
            icon: Icons.location_city_outlined,
            label: storeData.docs[0]["city"],
            isSmallScreen: isSmallScreen,
          ),
          const SizedBox(height: 12),
          _buildWebAddressRow(context, isSmallScreen),
          // if (storeData.docs[0]["description"] != null) ...[
          // const SizedBox(height: 16),
          // Text(
          // storeData.docs[0]["description"],
          // style: theme.textTheme.bodyLarge?.copyWith(
          // color: Colors.grey[600],
          // fontSize: isSmallScreen ? 14 : 16,
          // ),
          // ),
          // ],
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isSmallScreen,
  }) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Icon(
          icon,
          size: isSmallScreen ? 18 : 20,
          color: theme.primaryColor,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: isSmallScreen ? 14 : 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWebAddressRow(BuildContext context, bool isSmallScreen) {
    final theme = Theme.of(context);
    final webAddress = storeData.docs[0]["webAddress"];

    return InkWell(
      onTap: () => _launchWebsite(webAddress),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              Icons.language_rounded,
              size: isSmallScreen ? 18 : 20,
              color: theme.primaryColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                webAddress,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.primaryColor,
                  decoration: TextDecoration.underline,
                  fontSize: isSmallScreen ? 14 : 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchWebsite(String webAddress) async {
    try {
      final url = Uri(
        scheme: "https",
        host: webAddress,
      );
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      } else {
        debugPrint('Could not launch $url');
      }
    } catch (e) {
      debugPrint('Error launching website: $e');
    }
  }

  Widget _buildShareButton(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () => _handleShare(context),
      icon: const Icon(Icons.share),
      label: const Text('Share'),
    );
  }

  void _handleShare(BuildContext context) {
    final store = storeData.docs[0];
    clowdlink
      ..changeUserId(store["userId"])
      ..changeDescription(store["categories"])
      ..changeImage(store["photoUrl"])
      ..changeTitle(store["businessName"])
      ..createStoreLink();
  }
}

class _LoadingProfile extends StatelessWidget {
  const _LoadingProfile();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _ErrorProfile extends StatelessWidget {
  const _ErrorProfile();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text("Error loading profile"));
  }
}
