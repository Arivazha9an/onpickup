import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:dio/dio.dart';
import 'package:onpick/customer/controller/ride/controller/whare_to_controller.dart';

import '../../../../network/api_services.dart';
import '../../../../network/app_config.dart';
import '../../../view/Ride_Booking/home.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HOME CONTROLLER
// ─────────────────────────────────────────────────────────────────────────────

class HomeController extends GetxController {
  // Tab state
  final RxString activeTab = 'rides'.obs;

  // Scroll / header collapse
  final RxBool isHeaderCollapsed = false.obs;
  static const double collapseThreshold = 40.0;

  // Recent locations
  final RxList<Map<String, dynamic>> recentLocations =
      <Map<String, dynamic>>[].obs;
  final RxBool recentLoading = true.obs;

  final ScrollController scrollController = ScrollController();

  @override
  void onInit() {
    super.onInit();
    loadRecentLocations();
    scrollController.addListener(_onScroll);
  }

  @override
  void onClose() {
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    super.onClose();
  }

  // ── Scroll listener ────────────────────────────────────────────────────────

  void _onScroll() {
    final collapsed = scrollController.offset > collapseThreshold;
    if (collapsed != isHeaderCollapsed.value) {
      isHeaderCollapsed.value = collapsed;
    }
  }

  // ── Tab switch ─────────────────────────────────────────────────────────────

  void switchTab(String tab) => activeTab.value = tab;

  // ── Load recent locations ──────────────────────────────────────────────────

  Future<void> loadRecentLocations() async {
    recentLoading.value = true;
    try {
      final customerId = AppConfig.pref.getString('user_id') ?? '';
      final res = await AppConfig.get(
        ApiServices.auth,
        '/api/v1/ride/requests/recent-locations/$customerId?type=destination',
      );
      final data = res.data['data'] as List;
      recentLocations.value = data
          .map<Map<String, dynamic>>((e) => {
        'address': e['address'] as String,
        'lat':
        (e['location']['coordinates'][1] as num).toDouble(),
        'lng':
        (e['location']['coordinates'][0] as num).toDouble(),
        'usedAt': e['usedAt'] as String? ?? '',
      })
          .toList();
    } catch (e) {
      debugPrint('Recent locations error: $e');
    } finally {
      recentLoading.value = false;
    }
  }

  // ── Recent tile tap ────────────────────────────────────────────────────────

  Future<void> onRecentTap(Map<String, dynamic> recent) async {
    if (Get.isRegistered<LocationController>()) {
      Get.delete<LocationController>();
    }
    final loc = Get.put(LocationController());

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.deniedForever &&
          permission != LocationPermission.denied) {
        final pos = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
        final pickupLl = LatLng(pos.latitude, pos.longitude);
        try {
          final r = await Dio().get(
            'https://maps.googleapis.com/maps/api/geocode/json',
            queryParameters: {
              'latlng': '${pickupLl.latitude},${pickupLl.longitude}',
              'key': kMapsKey,
            },
          );
          final results = r.data['results'] as List;
          final addr = results.isNotEmpty
              ? results[0]['formatted_address'] as String
              : 'Current location';
          loc.setPickup(addr, pickupLl);
        } catch (_) {
          loc.setPickup('Current location', pickupLl);
        }
      }
    } catch (_) {}

    final dropLl = LatLng(recent['lat'], recent['lng']);
    loc.setDrop(recent['address'] as String, dropLl);

    Get.to(
          () => const InDriveSingleScreen(),
      transition: Transition.downToUp,
      duration: const Duration(milliseconds: 300),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String timeAgo(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (_) {
      return '';
    }
  }

  String get greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning ☀️';
    if (h < 17) return 'Good Afternoon 🌤️';
    return 'Good Evening 🌙';
  }
}

// NOTE: Replace `ApiConfig`, `ApiServices`, `LocationController`,
// `InDriveSingleScreen`, and `kMapsKey` with your actual imports.
const String kMapsKey = ApiServices.googleMapsApiKey;