// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:onpick/const/colors.dart';
// import 'package:onpick/driver/controller/ride/history_Controller.dart';
//
// class RideHistoryScreen extends StatelessWidget {
//   RideHistoryScreen({super.key});
//
//   final RideHistoryController controller = Get.put(RideHistoryController());
//
//   @override
//   Widget build(BuildContext context) {
//     final theme   = Theme.of(context);
//     final bg      = theme.scaffoldBackgroundColor;
//     final card    = theme.cardColor;
//     final divider = theme.dividerColor;
//     final t1      = theme.colorScheme.onSurface;
//     final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return GetBuilder<RideHistoryController>(
//       initState: (_) async => await controller.fetchRideHistory(),
//       builder: (controller) {
//         return Scaffold(
//           backgroundColor: bg,
//           appBar: AppBar(
//             backgroundColor: bg,
//             elevation: 0,
//             leading: GestureDetector(
//               onTap: () => Get.back(),
//               child: Icon(Icons.arrow_back, color: t1), // ✅ Fix 1
//             ),
//             centerTitle: true,
//             title: Text(
//               "Ride History",
//               style: TextStyle(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w700,
//                 color: t1, // ✅
//               ),
//             ),
//             actions: [
//               IconButton(
//                 icon: Icon(Icons.filter_list, color: t1), // ✅ Fix 2
//                 onPressed: () => _showStatusFilter(context),
//               ),
//             ],
//           ),
//           body: Obx(() {
//             if (controller.isLoading.value) {
//               return Center(
//                 child: CircularProgressIndicator(color: kPrimaryColor),
//               );
//             }
//
//             final grouped = controller.groupedRides;
//
//             if (grouped.isEmpty) {
//               return Center(
//                 child: Text(
//                   "No rides found",
//                   style: TextStyle(color: t2), // ✅
//                 ),
//               );
//             }
//
//             return SingleChildScrollView(
//               padding: const EdgeInsets.symmetric(horizontal: 20),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: grouped.entries.expand((entry) {
//                   return [
//                     _sectionTitle(entry.key, context), // ✅ Fix 3
//                     ...entry.value.map(
//                           (r) => _rideTile(
//                         context: context,
//                         time: _formatTime(r.createdAt),
//                         details: "${r.estimatedDistance} km • ${r.estimatedDuration} min",
//                         price: "\$${r.finalFare.toStringAsFixed(2)}",
//                         status: _statusText(r.status),
//                       ),
//                     ),
//                     const SizedBox(height: 20),
//                   ];
//                 }).toList(),
//               ),
//             );
//           }),
//         );
//       },
//     );
//   }
//
//   String _formatTime(DateTime dt) =>
//       TimeOfDay.fromDateTime(dt).format(Get.context!);
//
//   String _statusText(String s) => s[0].toUpperCase() + s.substring(1);
//
//   void _showStatusFilter(BuildContext context) {
//     final theme   = Theme.of(context);
//     final card    = theme.cardColor;
//     final divider = theme.dividerColor;
//     final t1      = theme.colorScheme.onSurface;
//
//     String temp = controller.selectedStatus.value;
//
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: card, // ✅
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (_) => StatefulBuilder(
//         builder: (context, setState) {
//           return Padding(
//             padding: const EdgeInsets.all(20),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 ...["All", "completed", "cancelled"].map(
//                       (s) => RadioListTile<String>(
//                     title: Text(
//                       s[0].toUpperCase() + s.substring(1),
//                       style: TextStyle(color: t1), // ✅
//                     ),
//                     value: s == "completed"
//                         ? "Completed"
//                         : s == "cancelled"
//                         ? "Cancelled"
//                         : "All",
//                     groupValue: temp,
//                     activeColor: kPrimaryColor,
//                     onChanged: (v) => setState(() => temp = v!),
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 SizedBox(
//                   width: double.infinity,
//                   child: ElevatedButton(
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: kPrimaryColor,
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(14),
//                       ),
//                     ),
//                     onPressed: () {
//                       controller.selectedStatus.value = temp;
//                       Navigator.pop(context);
//                     },
//                     child: const Text(
//                       "Apply Filter",
//                       style: TextStyle(color: Colors.white),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           );
//         },
//       ),
//     );
//   }
//
//   // ✅ Fix 3 — context parameter added
//   Widget _sectionTitle(String title, BuildContext context) {
//     final t2 = Theme.of(context).colorScheme.onSurface.withOpacity(0.5);
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 10),
//       child: Center(
//         child: Text(
//           title,
//           style: TextStyle(
//             color: t2, // ✅
//             fontSize: 15,
//             fontWeight: FontWeight.w700,
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _rideTile({
//     required BuildContext context,
//     required String time,
//     required String details,
//     required String price,
//     required String status,
//   }) {
//     final completed = status == "Completed";
//     final theme   = Theme.of(context);
//     final card    = theme.cardColor;
//     final divider = theme.dividerColor;
//     final t1      = theme.colorScheme.onSurface;
//     final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return Container(
//       margin: const EdgeInsets.only(bottom: 15),
//       padding: const EdgeInsets.all(18),
//       decoration: BoxDecoration(
//         color: card, // ✅ Fix 4 — tile background
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(color: divider), // ✅
//         boxShadow: [
//           BoxShadow(
//             color: t1.withOpacity(0.06), // ✅ Fix 4 — subtle shadow
//             blurRadius: 12,
//             offset: const Offset(0, 5),
//           ),
//         ],
//       ),
//       child: Row(
//         children: [
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   time,
//                   style: TextStyle(
//                     fontSize: 17,
//                     fontWeight: FontWeight.w600,
//                     color: t1, // ✅ Fix 5
//                   ),
//                 ),
//                 const SizedBox(height: 5),
//                 Text(
//                   details,
//                   style: TextStyle(color: t2, fontSize: 14), // ✅ Fix 5
//                 ),
//               ],
//             ),
//           ),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.end,
//             children: [
//               Text(
//                 price,
//                 style: TextStyle(
//                   fontSize: 18,
//                   fontWeight: FontWeight.bold,
//                   color: t1, // ✅ Fix 5
//                 ),
//               ),
//               const SizedBox(height: 6),
//               Container(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 12,
//                   vertical: 6,
//                 ),
//                 decoration: BoxDecoration(
//                   color: completed
//                       ? Colors.green.withOpacity(0.15) // ✅ softer badge
//                       : Colors.red.withOpacity(0.15),
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Text(
//                   status,
//                   style: TextStyle(
//                     color: completed ? Colors.green : Colors.red, // ✅
//                     fontWeight: FontWeight.w700,
//                     fontSize: 13,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }