// // lib/customer/view/Parcel/parcel_driver_offers.dart
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import 'model.dart';
//
//
// class ParcelDriverOffersScreen extends StatefulWidget {
//   const ParcelDriverOffersScreen({super.key});
//
//   @override
//   State<ParcelDriverOffersScreen> createState() =>
//       _ParcelDriverOffersScreenState();
// }
//
// class _ParcelDriverOffersScreenState
//     extends State<ParcelDriverOffersScreen> {
//   List<ParcelDriverOffer> _offers = const [
//     ParcelDriverOffer(
//       id: '1',
//       name: 'Rajan K.',
//       vehicle: 'Honda Activa · TN09-BX-1234',
//       rating: '4.9',
//       price: 115,
//       eta: '3 min',
//       avatar: 'R',
//     ),
//     ParcelDriverOffer(
//       id: '2',
//       name: 'Murugan S.',
//       vehicle: 'TVS Jupiter · TN22-CY-5678',
//       rating: '4.7',
//       price: 120,
//       eta: '5 min',
//       avatar: 'M',
//     ),
//     ParcelDriverOffer(
//       id: '3',
//       name: 'Arun P.',
//       vehicle: 'Bajaj Pulsar · TN01-AB-9900',
//       rating: '4.8',
//       price: 130,
//       eta: '7 min',
//       avatar: 'A',
//     ),
//     ParcelDriverOffer(
//       id: '4',
//       name: 'Senthil R.',
//       vehicle: 'Hero Splendor · TN05-ZZ-3322',
//       rating: '4.6',
//       price: 110,
//       eta: '10 min',
//       avatar: 'S',
//     ),
//   ];
//
//   bool _accepted = false;
//   String? _acceptedName;
//
//   void _onAccept(ParcelDriverOffer offer) {
//     HapticFeedback.heavyImpact();
//     setState(() {
//       _accepted = true;
//       _acceptedName = offer.name;
//     });
//   }
//
//   void _onDecline(String id) {
//     HapticFeedback.selectionClick();
//     setState(() => _offers = _offers.where((o) => o.id != id).toList());
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final bg   = Theme.of(context).scaffoldBackgroundColor;
//     final t1   = Theme.of(context).colorScheme.onSurface;
//     final t2   = t1.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       body: SafeArea(
//         child: Column(
//           children: [
//             // Header
//             Padding(
//               padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
//               child: Row(children: [
//                 Expanded(
//                   child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text('Driver Offers',
//                             style: TextStyle(
//                                 color: t1,
//                                 fontWeight: FontWeight.w800,
//                                 fontSize: 22)),
//                         Text(
//                             _offers.isEmpty && !_accepted
//                                 ? 'No offers yet'
//                                 : _accepted
//                                 ? 'Ride confirmed!'
//                                 : '${_offers.length} driver${_offers.length == 1 ? '' : 's'} responded',
//                             style: TextStyle(color: t2, fontSize: 13)),
//                       ]),
//                 ),
//                 if (!_accepted)
//                   GestureDetector(
//                     onTap: () => Navigator.pushNamed(
//                         context, ParcelRoutes.cancelReason),
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 14, vertical: 8),
//                       decoration: BoxDecoration(
//                           color: Colors.redAccent.withOpacity(0.12),
//                           borderRadius: BorderRadius.circular(10)),
//                       child: const Text('Cancel',
//                           style: TextStyle(
//                               color: Colors.redAccent,
//                               fontWeight: FontWeight.w700,
//                               fontSize: 13)),
//                     ),
//                   ),
//               ]),
//             ),
//             const SizedBox(height: 14),
//
//             // Route strip
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 20),
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 16, vertical: 10),
//                 decoration: BoxDecoration(
//                     color: kParcelPrimary.withOpacity(0.10),
//                     borderRadius: BorderRadius.circular(12)),
//                 child: Row(children: [
//                   const Icon(Icons.route_rounded,
//                       color: kParcelPrimary, size: 18),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                         'Anna Nagar → T. Nagar  •  Your offer: ₹120',
//                         style: const TextStyle(
//                             color: kParcelPrimary,
//                             fontSize: 12,
//                             fontWeight: FontWeight.w600)),
//                   ),
//                 ]),
//               ),
//             ),
//             const SizedBox(height: 14),
//
//             Expanded(
//               child: _accepted
//                   ? _AcceptedView(name: _acceptedName!, t1: t1, t2: t2)
//                   : _offers.isEmpty
//                   ? _EmptyView(t1: t1, t2: t2)
//                   : ListView.separated(
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 20),
//                 itemCount: _offers.length,
//                 separatorBuilder: (_, __) =>
//                 const SizedBox(height: 12),
//                 itemBuilder: (_, i) {
//                   final o = _offers[i];
//                   return _DriverOfferCard(
//                     offer: o,
//                     onAccept: () => _onAccept(o),
//                     onDecline: () => _onDecline(o.id),
//                   );
//                 },
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ─── Accepted state ───────────────────────────────────────────────────────────
//
// class _AcceptedView extends StatelessWidget {
//   final String name;
//   final Color t1;
//   final Color t2;
//   const _AcceptedView(
//       {required this.name, required this.t1, required this.t2});
//
//   @override
//   Widget build(BuildContext context) {
//     return Center(
//       child: Column(mainAxisSize: MainAxisSize.min, children: [
//         Container(
//           width: 90,
//           height: 90,
//           decoration: BoxDecoration(
//             color: Colors.green.withOpacity(0.12),
//             shape: BoxShape.circle,
//           ),
//           child: const Icon(Icons.check_circle_rounded,
//               color: Colors.green, size: 48),
//         ),
//         const SizedBox(height: 20),
//         Text('Offer Accepted!',
//             style: TextStyle(
//                 color: t1, fontSize: 22, fontWeight: FontWeight.w800)),
//         const SizedBox(height: 6),
//         Text('$name is on the way with your parcel',
//             style: TextStyle(color: t2, fontSize: 14),
//             textAlign: TextAlign.center),
//         const SizedBox(height: 28),
//         Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 40),
//           child: ParcelOrangeButton(
//             label: 'Track Delivery',
//             onTap: () {},
//           ),
//         ),
//       ]),
//     );
//   }
// }
//
// // ─── Empty state ──────────────────────────────────────────────────────────────
//
// class _EmptyView extends StatelessWidget {
//   final Color t1;
//   final Color t2;
//   const _EmptyView({required this.t1, required this.t2});
//
//   @override
//   Widget build(BuildContext context) {
//     return Center(
//       child: Column(mainAxisSize: MainAxisSize.min, children: [
//         Icon(Icons.search_off_rounded, color: t2, size: 52),
//         const SizedBox(height: 14),
//         Text('No more offers',
//             style: TextStyle(
//                 color: t1, fontSize: 18, fontWeight: FontWeight.w700)),
//         const SizedBox(height: 6),
//         Text('All drivers were declined.\nAdjust your fare and try again.',
//             style: TextStyle(color: t2, fontSize: 13),
//             textAlign: TextAlign.center),
//         const SizedBox(height: 24),
//         GestureDetector(
//           onTap: () => Navigator.pop(context),
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
//             decoration: BoxDecoration(
//               color: kParcelPrimary,
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: const Text('Adjust Fare',
//                 style: TextStyle(
//                     color: Colors.white, fontWeight: FontWeight.w700)),
//           ),
//         ),
//       ]),
//     );
//   }
// }
//
// // ─── Offer card ───────────────────────────────────────────────────────────────
//
// class _DriverOfferCard extends StatelessWidget {
//   final ParcelDriverOffer offer;
//   final VoidCallback onAccept;
//   final VoidCallback onDecline;
//
//   const _DriverOfferCard({
//     required this.offer,
//     required this.onAccept,
//     required this.onDecline,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final card    = Theme.of(context).cardColor;
//     final divider = Theme.of(context).dividerColor;
//     final t1      = Theme.of(context).colorScheme.onSurface;
//     final t2      = t1.withOpacity(0.5);
//
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//           color: card, borderRadius: BorderRadius.circular(18)),
//       child: Column(
//         children: [
//           // Driver info row
//           Row(children: [
//             // Avatar
//             Container(
//               width: 52,
//               height: 52,
//               decoration: BoxDecoration(
//                 color: kParcelPrimary.withOpacity(0.15),
//                 shape: BoxShape.circle,
//               ),
//               child: Center(
//                 child: Text(offer.avatar,
//                     style: const TextStyle(
//                         color: kParcelPrimary,
//                         fontWeight: FontWeight.w800,
//                         fontSize: 20)),
//               ),
//             ),
//             const SizedBox(width: 12),
//             Expanded(
//               child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(offer.name,
//                         style: TextStyle(
//                             color: t1,
//                             fontWeight: FontWeight.w700,
//                             fontSize: 15)),
//                     const SizedBox(height: 2),
//                     Text(offer.vehicle,
//                         style: TextStyle(color: t2, fontSize: 12),
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis),
//                   ]),
//             ),
//             Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
//               Text('₹${offer.price.toStringAsFixed(0)}',
//                   style: const TextStyle(
//                       color: kParcelPrimary,
//                       fontWeight: FontWeight.w900,
//                       fontSize: 20)),
//               Text('ETA: ${offer.eta}',
//                   style: TextStyle(color: t2, fontSize: 11)),
//             ]),
//           ]),
//           const SizedBox(height: 12),
//
//           // Rating row
//           Row(children: [
//             const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
//             const SizedBox(width: 4),
//             Text(offer.rating,
//                 style: TextStyle(
//                     color: t1, fontWeight: FontWeight.w600, fontSize: 13)),
//             const SizedBox(width: 6),
//             Text('Rating', style: TextStyle(color: t2, fontSize: 12)),
//             const Spacer(),
//             Icon(Icons.two_wheeler_rounded, color: t2, size: 16),
//             const SizedBox(width: 4),
//             Text('Bike', style: TextStyle(color: t2, fontSize: 12)),
//           ]),
//           const SizedBox(height: 14),
//
//           // Action buttons
//           Row(children: [
//             // Decline
//             Expanded(
//               child: GestureDetector(
//                 onTap: onDecline,
//                 child: Container(
//                   height: 46,
//                   decoration: BoxDecoration(
//                     border: Border.all(color: divider, width: 1.5),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Center(
//                     child: Text('Decline',
//                         style: TextStyle(
//                             color: t2,
//                             fontWeight: FontWeight.w700,
//                             fontSize: 14)),
//                   ),
//                 ),
//               ),
//             ),
//             const SizedBox(width: 10),
//             // Accept
//             Expanded(
//               flex: 2,
//               child: GestureDetector(
//                 onTap: onAccept,
//                 child: Container(
//                   height: 46,
//                   decoration: BoxDecoration(
//                     color: kParcelPrimary,
//                     borderRadius: BorderRadius.circular(12),
//                     boxShadow: [
//                       BoxShadow(
//                         color: kParcelPrimary.withOpacity(0.3),
//                         blurRadius: 8,
//                         offset: const Offset(0, 3),
//                       )
//                     ],
//                   ),
//                   child: const Center(
//                     child: Text('Accept Offer',
//                         style: TextStyle(
//                             color: Colors.white,
//                             fontWeight: FontWeight.w700,
//                             fontSize: 14)),
//                   ),
//                 ),
//               ),
//             ),
//           ]),
//         ],
//       ),
//     );
//   }
// }