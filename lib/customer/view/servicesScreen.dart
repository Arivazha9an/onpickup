import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../unUsedCodes/model.dart';
import '../../const/colors.dart';
import 'Ride_Booking/home.dart';

class ServicesController extends GetxController {
  void onCabTap(BuildContext context) {
    Get.to(() => const InDriveSingleScreen());
  }

  void onTaxxiTap(BuildContext context) {
    Get.to(() => const InDriveSingleScreen());
  }

  void onFoodTap(BuildContext context) {
    // TODO: Navigate to food delivery screen
    debugPrint('Food tapped');
  }

  void onParcelTap(BuildContext context) {

  }

  void onPharmacyTap(BuildContext context) {
    // Coming soon – no navigation
    Get.snackbar('Coming Soon', 'Pharmacy delivery will be available soon!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF333333),
        colorText: Colors.white,
        borderRadius: 12,
        margin: const EdgeInsets.all(16));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SERVICES SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ctrl = Get.isRegistered<ServicesController>()
        ? Get.find<ServicesController>()
        : Get.put(ServicesController());

    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
          horizontal: sw * 0.04, vertical: sh * 0.02),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: sh * 0.05),

        // ── Promo banner ───────────────────────────────────────────────────
        PromoBanner(c: c),
        SizedBox(height: sh * 0.025),

        // ── Ride section ───────────────────────────────────────────────────
        _SectionTitle(title: 'Ride', c: c),
        SizedBox(height: sh * 0.015),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: sw * 0.03,
          crossAxisSpacing: sw * 0.03,
          childAspectRatio: 0.95,
          children: [
            GestureDetector(
              onTap: () => ctrl.onCabTap(context),
              child: ServiceTile(
                  emoji: '🚗',
                  label: 'Car',
                  sub: '₹40 onwards',
                  enabled: true,
                  c: c),
            ),
            GestureDetector(
              onTap: () => ctrl.onTaxxiTap(context),
              child: ServiceTile(
                  emoji: '🚕',
                  label: 'Taxxi',
                  sub: '₹80 onwards',
                  enabled: true,
                  c: c),
            ),
          ],
        ),

        SizedBox(height: sh * 0.025),

        // ── Delivery section ───────────────────────────────────────────────
        _SectionTitle(title: 'Delivery', c: c),
        SizedBox(height: sh * 0.015),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: sw * 0.03,
          crossAxisSpacing: sw * 0.03,
          childAspectRatio: 0.95,
          children: [
            GestureDetector(
              onTap: () => ctrl.onFoodTap(context),
              child: ServiceTile(
                  emoji: '🍔',
                  label: 'Food',
                  sub: '30 min avg',
                  enabled: true,
                  c: c,
                  badge: 'HOT',
                  badgeColor: const Color(0xFFE05252)),
            ),
            GestureDetector(
              onTap: () => ctrl.onParcelTap(context),
              child: ServiceTile(
                  emoji: '📦',
                  label: 'Parcel',
                  sub: 'Same day',
                  enabled: true,
                  c: c),
            ),
            GestureDetector(
              onTap: () => ctrl.onPharmacyTap(context),
              child: ServiceTile(
                  emoji: '💊',
                  label: 'Pharmacy',
                  sub: 'Coming soon',
                  enabled: false,
                  c: c,
                  badge: 'SOON',
                  badgeColor: c.t3),
            ),
          ],
        ),

        SizedBox(height: sh * 0.04),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION TITLE
// ─────────────────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  final AppColors c;
  const _SectionTitle({required this.title, required this.c});

  @override
  Widget build(BuildContext context) => Text(
    title.toUpperCase(),
    style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: c.t2,
        letterSpacing: 0.6),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// PROMO BANNER
// ─────────────────────────────────────────────────────────────────────────────

class PromoBanner extends StatelessWidget {
  final AppColors c;
  const PromoBanner({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.divider)),
      child: Row(children: [
        Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
                color: kAmber.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16)),
            child: const Center(
                child: Text('🎁', style: TextStyle(fontSize: 26)))),
        const SizedBox(width: 14),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('First ride free!',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.t1)),
                  const SizedBox(height: 3),
                  Text('Use code ONPICK50 · Valid till Apr 30',
                      style: TextStyle(fontSize: 11, color: c.t2)),
                  const SizedBox(height: 5),
                  const Text('Claim offer →',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: kAmber)),
                ])),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SERVICE TILE  (shared – used in both ServicesScreen and RidesTab)
// ─────────────────────────────────────────────────────────────────────────────

class ServiceTile extends StatelessWidget {
  final String emoji, label, sub;
  final bool enabled;
  final String? badge;
  final Color? badgeColor;
  final VoidCallback? onTap;
  final AppColors c;

  const ServiceTile({
    super.key,
    required this.emoji,
    required this.label,
    required this.sub,
    required this.enabled,
    required this.c,
    this.badge,
    this.badgeColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: sw * 0.18,
                height: sw * 0.18,
                decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(60),
                    border: Border.all(color: c.divider)),
                child:
                Center(child: Text(emoji, style: const TextStyle(fontSize: 26))),
              ),
              Positioned(
                top: -12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 2, vertical: 3),
                  decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(6)),
                  child: Text(sub,
                      style: const TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ),
              if (badge != null)
                Positioned(
                  top: -12,
                  right: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: badgeColor ?? kPrimaryColor,
                        borderRadius: BorderRadius.circular(10)),
                    child: Text(badge!,
                        style: const TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ),
            ]),
        const SizedBox(height: 10),
        Flexible(
            child: Text(label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.t1))),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// RIDE CATEGORY SECTION  (shared – used in RidesTab)
// ─────────────────────────────────────────────────────────────────────────────

class RideCategorySection extends StatelessWidget {
  const RideCategorySection({super.key});

  static const List<_RideCategory> _categories = [
    _RideCategory(
        imageSource: 'https://onpickup.com/assets/box1-Cdi9imuX.png',
        isAsset: false,
        title: 'Book a Cab',
        subtitle: 'Comfortable car ride\nto your destination',
        onTap: _handleTaxiTap),
    _RideCategory(
        imageSource: 'https://onpickup.com/assets/box2-CjXz-Tj1.png',
        isAsset: false,
        title: 'City Ride',
        subtitle: 'Quick auto for your\neveryday commute',
        onTap: _handleCityTap),
    _RideCategory(
        imageSource: 'https://onpickup.com/assets/box4-COjm9RfU.jpeg',
        isAsset: false,
        title: 'Send Parcel',
        subtitle: 'Fast & safe delivery\nright to the door',
        onTap: _handleParcelTap),
  ];

  static void _handleTaxiTap() => debugPrint('Taxi tapped');
  static void _handleCityTap() => debugPrint('City ride tapped');
  static void _handleParcelTap() => debugPrint('Parcel tapped');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleColor = theme.colorScheme.onSurface;
    final subColor = titleColor.withOpacity(0.55);
    final isDark = theme.brightness == Brightness.dark;
    final sh = MediaQuery.of(context).size.height;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(0, 24, 0, 14),
        child: Text('Ride as you like it',
            style: TextStyle(
                color: titleColor,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3)),
      ),
      SizedBox(
        height: sh * 0.32,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, i) {
            final cat = _categories[i];
            return _RideCategoryCard(
                category: cat,
                isDark: isDark,
                titleColor: titleColor,
                subColor: subColor);
          },
        ),
      ),
    ]);
  }
}

class _RideCategory {
  final String imageSource;
  final bool isAsset;
  final String title, subtitle;
  final VoidCallback onTap;
  const _RideCategory({
    required this.imageSource,
    required this.isAsset,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

class _RideCategoryCard extends StatelessWidget {
  final _RideCategory category;
  final bool isDark;
  final Color titleColor, subColor;

  const _RideCategoryCard({
    required this.category,
    required this.isDark,
    required this.titleColor,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final cardWidth = sw * 0.62;

    return GestureDetector(
      onTap: category.onTap,
      child: SizedBox(
        width: cardWidth,
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: cardWidth,
                  height: sh * 0.18,
                  child: category.isAsset
                      ? Image.asset(category.imageSource,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _PlaceholderImage(isDark: isDark))
                      : Image.network(category.imageSource,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) =>
                      progress == null
                          ? child
                          : _PlaceholderImage(isDark: isDark),
                      errorBuilder: (_, __, ___) =>
                          _PlaceholderImage(isDark: isDark)),
                ),
              ),
              const SizedBox(height: 10),
              Text(category.title,
                  style: TextStyle(
                      color: titleColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2)),
              const SizedBox(height: 4),
              Text(category.subtitle,
                  style: TextStyle(color: subColor, fontSize: 13, height: 1.45),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ]),
      ),
    );
  }
}

class _PlaceholderImage extends StatelessWidget {
  final bool isDark;
  const _PlaceholderImage({required this.isDark});

  @override
  Widget build(BuildContext context) => Container(
    color: isDark
        ? const Color(0xFF2C2C2E)
        : const Color(0xFFE5E5EA),
    child: Center(
        child: Icon(Icons.image_outlined,
            size: 36,
            color: isDark ? Colors.white24 : Colors.black26)),
  );
}