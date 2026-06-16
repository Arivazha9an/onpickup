import 'package:flutter/material.dart';

import '../customer/view/homescreen.dart';



class AppRoutes {
  static const String home = '/';
  static const String pickupLocation = '/pickup-location';
  static const String dropoffLocation = '/dropoff-location';
  static const String rideType = '/ride-type';
  static const String schedule = '/schedule';
  static const String parcelFare = '/parcel-fare';
  static const String searchingDrivers = '/searching-drivers';
  static const String myOrders = '/my-orders';

  static Map<String, WidgetBuilder> get routes => {
    home: (_) => const HomeScreen(),
    // pickupLocation: (_) => const PickupLocationScreen(),
    // dropoffLocation: (_) => const DropoffLocationScreen(),
    // rideType: (_) => const RideTypeScreen(),
    // schedule: (_) => const ScheduleScreen(),
    // parcelFare: (_) => const ParcelFareScreen(),
    // searchingDrivers: (_) => const SearchingDriversScreen(),
    // myOrders: (_) => const MyOrdersScreen(),
  };
}