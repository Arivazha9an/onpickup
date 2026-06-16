// // lib/customer/view/Parcel/parcel_models.dart
// import 'package:flutter/material.dart';
// // ─────────────────────────────────────────────────────────────────────────────
// // ROUTE NAMES
// // ─────────────────────────────────────────────────────────────────────────────
//
// class ParcelRoutes {
//   static const String vehicleSelect  = '/parcel/vehicle-select';
//   static const String parcelType     = '/parcel/type';
//   static const String routeSelect    = '/parcel/route-select';
//   static const String locationSelect = '/parcel/location-select';
//   static const String schedule       = '/parcel/schedule';
//   static const String fare           = '/parcel/fare';
//   static const String driverRequest  = '/parcel/driver-request';
//   static const String driverOffers   = '/parcel/driver-offers';
//   static const String cancelReason   = '/parcel/cancel-reason';
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // ARGS & MODELS
// // ─────────────────────────────────────────────────────────────────────────────
//
// class ParcelLocationArgs {
//   final bool isPickup;
//   const ParcelLocationArgs({required this.isPickup});
// }
//
// class ParcelBookingState {
//   String vehicleType;
//   String parcelType;
//   String routeType;       // 'city' | 'intercity'
//   String pickupAddress;
//   String dropAddress;
//   bool sendNow;
//   DateTime? scheduledAt;
//   double fareOffer;
//
//   ParcelBookingState({
//     this.vehicleType   = '',
//     this.parcelType    = '',
//     this.routeType     = 'city',
//     this.pickupAddress = '',
//     this.dropAddress   = '',
//     this.sendNow       = true,
//     this.scheduledAt,
//     this.fareOffer     = 120,
//   });
// }
//
// class ParcelDriverOffer {
//   final String id;
//   final String name;
//   final String vehicle;
//   final String rating;
//   final double price;
//   final String eta;
//   final String avatar;
//
//   const ParcelDriverOffer({
//     required this.id,
//     required this.name,
//     required this.vehicle,
//     required this.rating,
//     required this.price,
//     required this.eta,
//     required this.avatar,
//   });
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // SHARED WIDGETS (used across parcel screens)
// // ─────────────────────────────────────────────────────────────────────────────
//
//
//
// const Color kParcelPrimary = Color(0xFFFF7A00);
//
// class ParcelAppBar extends StatelessWidget implements PreferredSizeWidget {
//   final String title;
//   final List<Widget>? actions;
//   const ParcelAppBar({super.key, required this.title, this.actions});
//
//   @override
//   Size get preferredSize => const Size.fromHeight(60);
//
//   @override
//   Widget build(BuildContext context) {
//     final t1 = Theme.of(context).colorScheme.onSurface;
//     final bg = Theme.of(context).scaffoldBackgroundColor;
//     return AppBar(
//       backgroundColor: bg,
//       elevation: 0,
//       surfaceTintColor: Colors.transparent,
//       leading: IconButton(
//         icon: Icon(Icons.arrow_back_ios_new_rounded, color: t1, size: 20),
//         onPressed: () => Navigator.pop(context),
//       ),
//       title: Text(
//         title,
//         style: TextStyle(
//             color: t1, fontWeight: FontWeight.w700, fontSize: 17),
//       ),
//       centerTitle: true,
//       actions: actions,
//     );
//   }
// }
//
// class ParcelOrangeButton extends StatelessWidget {
//   final String label;
//   final VoidCallback onTap;
//   final bool enabled;
//   const ParcelOrangeButton({
//     super.key,
//     required this.label,
//     required this.onTap,
//     this.enabled = true,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return SizedBox(
//       width: double.infinity,
//       height: 54,
//       child: ElevatedButton(
//         onPressed: enabled ? onTap : null,
//         style: ElevatedButton.styleFrom(
//           backgroundColor: kParcelPrimary,
//           disabledBackgroundColor: kParcelPrimary.withOpacity(0.35),
//           foregroundColor: Colors.white,
//           shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(14)),
//           elevation: 0,
//         ),
//         child: Text(label,
//             style: const TextStyle(
//                 fontSize: 16, fontWeight: FontWeight.w700)),
//       ),
//     );
//   }
// }
//
// class ParcelSectionCard extends StatelessWidget {
//   final Widget child;
//   final EdgeInsets? padding;
//   const ParcelSectionCard({super.key, required this.child, this.padding});
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: double.infinity,
//       padding: padding ?? const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Theme.of(context).cardColor,
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: child,
//     );
//   }
// }
//
// class ParcelSummaryRow extends StatelessWidget {
//   final String label;
//   final String value;
//   const ParcelSummaryRow({super.key, required this.label, required this.value});
//
//   @override
//   Widget build(BuildContext context) {
//     final t1 = Theme.of(context).colorScheme.onSurface;
//     final t2 = t1.withOpacity(0.5);
//     return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
//       Text(label, style: TextStyle(color: t2, fontSize: 13)),
//       Text(value,
//           style: TextStyle(
//               color: t1, fontWeight: FontWeight.w600, fontSize: 13)),
//     ]);
//   }
// }