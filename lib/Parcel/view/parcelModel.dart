// lib/models/parcel_model.dart
import 'package:google_maps_flutter/google_maps_flutter.dart';

class ParcelLocation {
  final String address;
  final String shortAddress;
  final LatLng latLng;

  const ParcelLocation({
    required this.address,
    required this.shortAddress,
    required this.latLng,
  });
}

class SenderReceiverDetails {
  String senderName;
  String senderPhone;
  String receiverName;
  String receiverPhone;

  SenderReceiverDetails({
    this.senderName = '',
    this.senderPhone = '',
    this.receiverName = '',
    this.receiverPhone = '',
  });
}

class ParcelOrder {
  ParcelLocation? pickup;
  ParcelLocation? dropoff;
  SenderReceiverDetails? senderReceiver;
  DateTime? scheduledTime;
  bool isNow;
  double fare;
  String comment;
  String vehicleType;

  ParcelOrder({
    this.pickup,
    this.dropoff,
    this.senderReceiver,
    this.scheduledTime,
    this.isNow = true,
    this.fare = 0,
    this.comment = '',
    this.vehicleType = 'Car',
  });
}

class DriverModel {
  final String id;
  final String name;
  final String vehicleModel;
  final String vehicleNumber;
  final String vehicleType;
  final double rating;
  final int totalRides;
  final String photoUrl;
  final LatLng location;
  final int eta;
  final bool isPlatinum;

  const DriverModel({
    required this.id,
    required this.name,
    required this.vehicleModel,
    required this.vehicleNumber,
    required this.vehicleType,
    required this.rating,
    required this.totalRides,
    required this.photoUrl,
    required this.location,
    required this.eta,
    this.isPlatinum = false,
  });
}