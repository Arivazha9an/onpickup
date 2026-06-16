import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:onpick/driver/controller/dash%20board/driver_dash%20board_service.dart';
import 'package:onpick/driver/model/ride/driver_dashboard_model.dart';
import 'package:onpick/main.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/shared/sockets/driver_sockets.dart';
import 'package:onpick/utils/toast.dart';

class DriverDashboardController extends GetxController {
  DriverDashboardController();

  final DriverSocketService driverService = DriverSocketService();

  // Add these to the controller

  // ── Stats (filtered) ───────────────────────────────────────────────────────
  RxInt statTrips = 0.obs;
  RxDouble statEarnings = 0.0.obs;
  RxDouble statRating = 0.0.obs;
  RxInt statTotalRatings = 0.obs;
  RxBool statsLoading = false.obs;
  RxString activeFilter = 'today'.obs; // 'today' | 'week' | 'month'

  @override
@override
  void onInit() {
    super.onInit();

    // ✅ AUTO SELECT DEFAULT SERVICE
    rideSelected.value = true;

    final driverId = AppConfig.pref.getString("user_id") ?? "driver-001";
   // driverService.connect(driverId, kUserTypeDriver);

    driverService.onDriverStatusRecovered = (bool wasOnline, bool isOnRide) {
      isOnline.value = wasOnline;
    };

    fetchStats('today');
  }

  String _formatDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> fetchStats(String filter) async {
    activeFilter.value = filter;
    statsLoading.value = true;

    try {
      final now = DateTime.now();
      String start, end;

      if (filter == 'today') {
        start = _formatDate(now);
        end = _formatDate(now);
      } else if (filter == 'week') {
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        start = _formatDate(weekStart);
        end = _formatDate(now);
      } else {
        start = _formatDate(DateTime(now.year, now.month, 1));
        end = _formatDate(now);
      }

      final stats = await DriverDashboardService.fetchStats(
        startDate: start,
        endDate: end,
      );

      statTrips.value = stats.totalTrips;
      statEarnings.value = stats.totalEarnings;
      statRating.value = stats.averageRating;
      statTotalRatings.value = stats.totalRatings;

    } catch (e) {
      debugPrint('Stats fetch error: $e');
    } finally {
      statsLoading.value = false;
    }
  }

  // ── UI state ───────────────────────────────────────────────────────────────
  RxBool isOnline = false.obs;
  RxBool isLoading = false.obs;

  // ── Dashboard data ─────────────────────────────────────────────────────────
  RxInt todayTrips = 0.obs;
  RxDouble todayEarnings = 0.0.obs;
  RxDouble rating = 0.0.obs;
  RxDouble totalRatings = 0.0.obs;

  // ── Services ───────────────────────────────────────────────────────────────
  RxBool rideSelected = true.obs;
  RxBool foodSelected = false.obs;
  RxBool parcelSelected = false.obs;
  RxBool rentalSelected = false.obs;

  bool rideEnabled = true;
  bool foodEnabled = false;
  bool parcelEnabled = false;
  bool rentalEnabled = false;

  bool get hasAnyServiceSelected =>
      rideSelected.value ||
      foodSelected.value ||
      parcelSelected.value ||
      rentalSelected.value;

  Timer? _availabilityTimer;

  // ─────────────────────────────────────────────────────────────────────────

  // ─────────────────────────────────────────────────────────────────────────
  // TOGGLE ONLINE
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> toggleOnline(bool val) async {
    if (val && !hasAnyServiceSelected) {
      showAppToast("Please select at least one service before going online");
      // showToast("Please select at least one service before going online");
      return;
    }
    if (val) {
      if (!driverService.isConnected) {
        showAppToast("Connecting... please wait",);
        // showToast("Connecting... please wait");
        return;
      }

      try {
        isLoading.value = true;
        final success = await driverService.goOnline("economy");
        if (success) {
          isOnline.value = true;
          showAppToast("You are now Online ",type: ToastType.success);
          // showToast("You are now Online ");
        } else {
          isOnline.value = false;
          showAppToast("Failed to go online. Try again.");
          // showToast("Failed to go online. Try again.");
        }
      } catch (e) {
        isOnline.value = false;
        showAppToast("Connection error. Please retry.");
        // showToast("Connection error. Please retry.");
      } finally {
        isLoading.value = false;
      }
    } else {
      try {
        driverService.goOffline();
        isOnline.value = false;
        showAppToast("You are Offline");
        // showToast("You are Offline");
      } catch (e) {
        showAppToast("Failed to go offline");
        // showToast("Failed to go offline");
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DASHBOARD FETCH
  // ─────────────────────────────────────────────────────────────────────────


  // ─────────────────────────────────────────────────────────────────────────
  // SERVICES
  // ─────────────────────────────────────────────────────────────────────────

  void toggleService(RxBool service, {required bool enabled}) {
    if (!enabled) {
      showAppToast("Service not started",type: ToastType.success);
      // showToast("Service not started");
      return;
    }
    if (isOnline.value) {
      showAppToast("Please go offline to change services");
      // showToast("Please go offline to change services");
      return;
    }
    service.value = !service.value;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LOCATION
  // ─────────────────────────────────────────────────────────────────────────

  Future<Position> _getCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception("Location disabled");
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      permission = await Geolocator.requestPermission();
    }
    return Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  void _stopAvailabilityTimer() {
    _availabilityTimer?.cancel();
    _availabilityTimer = null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  void onClose() {
    driverService.disconnect();
    _stopAvailabilityTimer();
    super.onClose();
  }
}
