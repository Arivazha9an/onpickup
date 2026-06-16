// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// void main() {
//   runApp(const ParcelApp());
// }
//
// // ─── App Entry ───────────────────────────────────────────────────────────────
// class ParcelApp extends StatefulWidget {
//   const ParcelApp({super.key});
//   @override
//   State<ParcelApp> createState() => _ParcelAppState();
// }
//
// class _ParcelAppState extends State<ParcelApp> {
//   ThemeMode _themeMode = ThemeMode.dark;
//
//   void toggleTheme() =>
//       setState(() => _themeMode =
//       _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Parcel Delivery',
//       debugShowCheckedModeBanner: false,
//       themeMode: _themeMode,
//       theme: AppTheme.light,
//       darkTheme: AppTheme.dark,
//       initialRoute: '/',
//       onGenerateRoute: (settings) => AppRouter.generate(settings, toggleTheme),
//     );
//   }
// }
//
// // ─── Theme ───────────────────────────────────────────────────────────────────
// class AppTheme {
//   static const primary = Color(0xFFFF7A00);
//
//   static ThemeData get dark => ThemeData(
//     brightness: Brightness.dark,
//     scaffoldBackgroundColor: const Color(0xFF111111),
//     cardColor: const Color(0xFF1E1E1E),
//     dividerColor: const Color(0xFF2C2C2C),
//     colorScheme: const ColorScheme.dark(
//       primary: primary,
//       surface: Color(0xFF1E1E1E),
//       onSurface: Colors.white,
//     ),
//     useMaterial3: true,
//   );
//
//   static ThemeData get light => ThemeData(
//     brightness: Brightness.light,
//     scaffoldBackgroundColor: const Color(0xFFF5F5F5),
//     cardColor: Colors.white,
//     dividerColor: const Color(0xFFE0E0E0),
//     colorScheme: const ColorScheme.light(
//       primary: primary,
//       surface: Colors.white,
//       onSurface: Color(0xFF111111),
//     ),
//     useMaterial3: true,
//   );
// }
//
// // ─── Router ──────────────────────────────────────────────────────────────────
// class AppRouter {
//   static Route generate(RouteSettings s, VoidCallback toggleTheme) {
//     Widget page;
//     switch (s.name) {
//       case '/':
//         page = HomeScreen(toggleTheme: toggleTheme);
//         break;
//       case '/vehicle-select':
//         page = const VehicleSelectScreen();
//         break;
//       case '/parcel-type':
//         page = const ParcelTypeScreen();
//         break;
//       case '/route-select':
//         page = const RouteSelectScreen();
//         break;
//       case '/location-select':
//         page = RouteLocationScreen(args: s.arguments as RouteArgs?);
//         break;
//       case '/schedule':
//         page = const ScheduleScreen();
//         break;
//       case '/fare':
//         page = const FareScreen();
//         break;
//       case '/driver-request':
//         page = const DriverRequestScreen();
//         break;
//       case '/driver-offers':
//         page = const DriverOffersScreen();
//         break;
//       case '/cancel-reason':
//         page = const CancelReasonScreen();
//         break;
//       default:
//         page = HomeScreen(toggleTheme: toggleTheme);
//     }
//     return MaterialPageRoute(builder: (_) => page, settings: s);
//   }
// }
//
// // ─── Models ──────────────────────────────────────────────────────────────────
// class RouteArgs {
//   final bool isPickup;
//   RouteArgs({required this.isPickup});
// }
//
// class DriverOffer {
//   final String name;
//   final String vehicle;
//   final String rating;
//   final String price;
//   final String eta;
//   final String avatar;
//   DriverOffer(
//       {required this.name,
//         required this.vehicle,
//         required this.rating,
//         required this.price,
//         required this.eta,
//         required this.avatar});
// }
//
// // ─── Shared Widgets ───────────────────────────────────────────────────────────
// class AppBar2 extends StatelessWidget implements PreferredSizeWidget {
//   final String title;
//   final List<Widget>? actions;
//   const AppBar2({super.key, required this.title, this.actions});
//
//   @override
//   Size get preferredSize => const Size.fromHeight(60);
//
//   @override
//   Widget build(BuildContext context) {
//     final t1 = Theme.of(context).colorScheme.onSurface;
//     return AppBar(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       elevation: 0,
//       leading: IconButton(
//         icon: Icon(Icons.arrow_back_ios_new_rounded, color: t1, size: 20),
//         onPressed: () => Navigator.pop(context),
//       ),
//       title: Text(title,
//           style: TextStyle(
//               color: t1, fontWeight: FontWeight.w700, fontSize: 17)),
//       centerTitle: true,
//       actions: actions,
//     );
//   }
// }
//
// class OrangeButton extends StatelessWidget {
//   final String label;
//   final VoidCallback onTap;
//   final bool fullWidth;
//   const OrangeButton(
//       {super.key,
//         required this.label,
//         required this.onTap,
//         this.fullWidth = true});
//
//   @override
//   Widget build(BuildContext context) {
//     return SizedBox(
//       width: fullWidth ? double.infinity : null,
//       height: 54,
//       child: ElevatedButton(
//         onPressed: onTap,
//         style: ElevatedButton.styleFrom(
//           backgroundColor: AppTheme.primary,
//           foregroundColor: Colors.white,
//           shape:
//           RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
//           elevation: 0,
//         ),
//         child: Text(label,
//             style:
//             const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
//       ),
//     );
//   }
// }
//
// class SectionCard extends StatelessWidget {
//   final Widget child;
//   final EdgeInsets? padding;
//   const SectionCard({super.key, required this.child, this.padding});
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
// // ─── 1. HOME SCREEN ──────────────────────────────────────────────────────────
// class HomeScreen extends StatelessWidget {
//   final VoidCallback toggleTheme;
//   const HomeScreen({super.key, required this.toggleTheme});
//
//   @override
//   Widget build(BuildContext context) {
//     final w = MediaQuery.of(context).size.width;
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//     final isDark = theme.brightness == Brightness.dark;
//
//     return Scaffold(
//       backgroundColor: bg,
//       body: SafeArea(
//         child: Column(
//           children: [
//             // Top bar
//             Padding(
//               padding:
//               const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                     Text('Good Morning 👋',
//                         style: TextStyle(color: t2, fontSize: 13)),
//                     const SizedBox(height: 2),
//                     Text('Send a Parcel',
//                         style: TextStyle(
//                             color: t1,
//                             fontSize: 22,
//                             fontWeight: FontWeight.w800)),
//                   ]),
//                   Row(children: [
//                     GestureDetector(
//                       onTap: toggleTheme,
//                       child: Container(
//                         padding: const EdgeInsets.all(10),
//                         decoration: BoxDecoration(
//                             color: card,
//                             borderRadius: BorderRadius.circular(12)),
//                         child: Icon(
//                             isDark
//                                 ? Icons.light_mode_rounded
//                                 : Icons.dark_mode_rounded,
//                             color: t1,
//                             size: 20),
//                       ),
//                     ),
//                     const SizedBox(width: 10),
//                     Container(
//                       padding: const EdgeInsets.all(10),
//                       decoration: BoxDecoration(
//                           color: card,
//                           borderRadius: BorderRadius.circular(12)),
//                       child: Icon(Icons.notifications_none_rounded,
//                           color: t1, size: 20),
//                     ),
//                   ]),
//                 ],
//               ),
//             ),
//
//             Expanded(
//               child: SingleChildScrollView(
//                 padding: const EdgeInsets.symmetric(horizontal: 20),
//                 child: Column(
//                   children: [
//                     // Map placeholder
//                     Container(
//                       height: w * 0.5,
//                       decoration: BoxDecoration(
//                         color: card,
//                         borderRadius: BorderRadius.circular(20),
//                         image: const DecorationImage(
//                           image: NetworkImage(
//                               'https://maps.googleapis.com/maps/api/staticmap?center=Chennai&zoom=13&size=600x300&key=DEMO'),
//                           fit: BoxFit.cover,
//                           onError: _mapErrorBuilder,
//                         ),
//                       ),
//                       child: Container(
//                         decoration: BoxDecoration(
//                           borderRadius: BorderRadius.circular(20),
//                           color: card.withOpacity(0.85),
//                         ),
//                         child: Center(
//                           child: Column(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Icon(Icons.map_rounded,
//                                   color: AppTheme.primary, size: 40),
//                               const SizedBox(height: 8),
//                               Text('Map View',
//                                   style: TextStyle(
//                                       color: t1,
//                                       fontWeight: FontWeight.w600,
//                                       fontSize: 16)),
//                               Text('Chennai, Tamil Nadu',
//                                   style: TextStyle(color: t2, fontSize: 13)),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(height: 20),
//
//                     // Send Parcel Card
//                     SectionCard(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text('Quick Send',
//                               style: TextStyle(
//                                   color: t1,
//                                   fontWeight: FontWeight.w700,
//                                   fontSize: 15)),
//                           const SizedBox(height: 14),
//                           // Pickup
//                           _LocationRow(
//                             icon: Icons.radio_button_checked,
//                             iconColor: AppTheme.primary,
//                             hint: 'Pickup Location',
//                             sub: 'Tap to set current location',
//                             t1: t1,
//                             t2: t2,
//                           ),
//                           Padding(
//                             padding: const EdgeInsets.only(left: 11),
//                             child: Container(
//                                 height: 26,
//                                 width: 2,
//                                 color: Theme.of(context).dividerColor),
//                           ),
//                           // Drop
//                           _LocationRow(
//                             icon: Icons.location_on_rounded,
//                             iconColor: Colors.redAccent,
//                             hint: 'Drop Location',
//                             sub: 'Where to send?',
//                             t1: t1,
//                             t2: t2,
//                           ),
//                         ],
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//
//                     // Service cards
//                     Row(children: [
//                       Text('Services',
//                           style: TextStyle(
//                               color: t1,
//                               fontWeight: FontWeight.w700,
//                               fontSize: 15)),
//                     ]),
//                     const SizedBox(height: 12),
//                     Row(
//                       children: [
//                         _ServiceCard(
//                           icon: Icons.inventory_2_rounded,
//                           label: 'Send Parcel',
//                           color: AppTheme.primary,
//                           onTap: () =>
//                               Navigator.pushNamed(context, '/vehicle-select'),
//                         ),
//                         const SizedBox(width: 12),
//                         _ServiceCard(
//                           icon: Icons.history_rounded,
//                           label: 'History',
//                           color: Colors.blueAccent,
//                           onTap: () {},
//                         ),
//                         const SizedBox(width: 12),
//                         _ServiceCard(
//                           icon: Icons.headset_mic_rounded,
//                           label: 'Support',
//                           color: Colors.green,
//                           onTap: () {},
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 20),
//
//                     OrangeButton(
//                       label: 'Send a Parcel Now',
//                       onTap: () =>
//                           Navigator.pushNamed(context, '/vehicle-select'),
//                     ),
//                     const SizedBox(height: 20),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// void _mapErrorBuilder(Object e, StackTrace? s) {}
//
// class _LocationRow extends StatelessWidget {
//   final IconData icon;
//   final Color iconColor;
//   final String hint;
//   final String sub;
//   final Color t1;
//   final Color t2;
//   const _LocationRow(
//       {required this.icon,
//         required this.iconColor,
//         required this.hint,
//         required this.sub,
//         required this.t1,
//         required this.t2});
//
//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       children: [
//         Icon(icon, color: iconColor, size: 22),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Text(hint,
//                 style: TextStyle(
//                     color: t1, fontWeight: FontWeight.w600, fontSize: 14)),
//             Text(sub, style: TextStyle(color: t2, fontSize: 12)),
//           ]),
//         ),
//         Icon(Icons.chevron_right_rounded, color: t2),
//       ],
//     );
//   }
// }
//
// class _ServiceCard extends StatelessWidget {
//   final IconData icon;
//   final String label;
//   final Color color;
//   final VoidCallback onTap;
//   const _ServiceCard(
//       {required this.icon,
//         required this.label,
//         required this.color,
//         required this.onTap});
//
//   @override
//   Widget build(BuildContext context) {
//     final card = Theme.of(context).cardColor;
//     final t1 = Theme.of(context).colorScheme.onSurface;
//     return Expanded(
//       child: GestureDetector(
//         onTap: onTap,
//         child: Container(
//           padding: const EdgeInsets.symmetric(vertical: 16),
//           decoration: BoxDecoration(
//               color: card, borderRadius: BorderRadius.circular(14)),
//           child: Column(children: [
//             Container(
//               padding: const EdgeInsets.all(10),
//               decoration: BoxDecoration(
//                   color: color.withOpacity(0.15),
//                   borderRadius: BorderRadius.circular(10)),
//               child: Icon(icon, color: color, size: 22),
//             ),
//             const SizedBox(height: 8),
//             Text(label,
//                 style: TextStyle(
//                     color: t1, fontSize: 12, fontWeight: FontWeight.w600)),
//           ]),
//         ),
//       ),
//     );
//   }
// }
//
// // ─── 2. VEHICLE SELECT ───────────────────────────────────────────────────────
// class VehicleSelectScreen extends StatefulWidget {
//   const VehicleSelectScreen({super.key});
//   @override
//   State<VehicleSelectScreen> createState() => _VehicleSelectScreenState();
// }
//
// class _VehicleSelectScreenState extends State<VehicleSelectScreen> {
//   int _selected = 0;
//
//   final vehicles = [
//     {'icon': Icons.two_wheeler_rounded, 'name': 'Bike', 'desc': 'Up to 10 kg', 'tag': 'Fast'},
//     {'icon': Icons.directions_car_rounded, 'name': 'Car', 'desc': 'Up to 30 kg', 'tag': 'Popular'},
//     {'icon': Icons.local_shipping_rounded, 'name': 'Van', 'desc': 'Up to 100 kg', 'tag': ''},
//     {'icon': Icons.fire_truck_rounded, 'name': 'Truck', 'desc': 'Up to 500 kg', 'tag': 'Heavy'},
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: AppBar2(title: 'Select Vehicle'),
//       body: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           children: [
//             Expanded(
//               child: GridView.builder(
//                 itemCount: vehicles.length,
//                 gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                     crossAxisCount: 2,
//                     crossAxisSpacing: 14,
//                     mainAxisSpacing: 14,
//                     childAspectRatio: 1.1),
//                 itemBuilder: (_, i) {
//                   final v = vehicles[i];
//                   final sel = _selected == i;
//                   return GestureDetector(
//                     onTap: () => setState(() => _selected = i),
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 200),
//                       decoration: BoxDecoration(
//                         color: sel
//                             ? AppTheme.primary.withOpacity(0.12)
//                             : card,
//                         borderRadius: BorderRadius.circular(18),
//                         border: Border.all(
//                           color: sel
//                               ? AppTheme.primary
//                               : Colors.transparent,
//                           width: 2,
//                         ),
//                       ),
//                       child: Stack(
//                         children: [
//                           Center(
//                             child: Column(
//                               mainAxisSize: MainAxisSize.min,
//                               children: [
//                                 Icon(v['icon'] as IconData,
//                                     color: sel ? AppTheme.primary : t2,
//                                     size: 44),
//                                 const SizedBox(height: 10),
//                                 Text(v['name'] as String,
//                                     style: TextStyle(
//                                         color: t1,
//                                         fontWeight: FontWeight.w700,
//                                         fontSize: 15)),
//                                 const SizedBox(height: 4),
//                                 Text(v['desc'] as String,
//                                     style:
//                                     TextStyle(color: t2, fontSize: 12)),
//                               ],
//                             ),
//                           ),
//                           if ((v['tag'] as String).isNotEmpty)
//                             Positioned(
//                               top: 10,
//                               right: 10,
//                               child: Container(
//                                 padding: const EdgeInsets.symmetric(
//                                     horizontal: 8, vertical: 3),
//                                 decoration: BoxDecoration(
//                                   color: AppTheme.primary,
//                                   borderRadius: BorderRadius.circular(6),
//                                 ),
//                                 child: Text(v['tag'] as String,
//                                     style: const TextStyle(
//                                         color: Colors.white,
//                                         fontSize: 10,
//                                         fontWeight: FontWeight.w700)),
//                               ),
//                             ),
//                         ],
//                       ),
//                     ),
//                   );
//                 },
//               ),
//             ),
//             const SizedBox(height: 16),
//             OrangeButton(
//               label: 'Continue',
//               onTap: () => Navigator.pushNamed(context, '/parcel-type'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ─── 3. PARCEL TYPE SELECT ────────────────────────────────────────────────────
// class ParcelTypeScreen extends StatefulWidget {
//   const ParcelTypeScreen({super.key});
//   @override
//   State<ParcelTypeScreen> createState() => _ParcelTypeScreenState();
// }
//
// class _ParcelTypeScreenState extends State<ParcelTypeScreen> {
//   int _selected = 0;
//
//   final types = [
//     {'icon': Icons.phone_android_rounded, 'name': 'Electronics', 'color': Colors.blue},
//     {'icon': Icons.checkroom_rounded, 'name': 'Clothing', 'color': Colors.purple},
//     {'icon': Icons.fastfood_rounded, 'name': 'Food', 'color': Colors.orange},
//     {'icon': Icons.medical_services_rounded, 'name': 'Medicine', 'color': Colors.green},
//     {'icon': Icons.library_books_rounded, 'name': 'Documents', 'color': Colors.red},
//     {'icon': Icons.more_horiz_rounded, 'name': 'Others', 'color': Colors.grey},
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: AppBar2(title: 'Parcel Type'),
//       body: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('What are you sending?',
//                 style: TextStyle(
//                     color: t1, fontWeight: FontWeight.w700, fontSize: 18)),
//             const SizedBox(height: 6),
//             Text('Select the category of your parcel',
//                 style: TextStyle(color: t2, fontSize: 13)),
//             const SizedBox(height: 20),
//             Expanded(
//               child: GridView.builder(
//                 itemCount: types.length,
//                 gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                     crossAxisCount: 3,
//                     crossAxisSpacing: 12,
//                     mainAxisSpacing: 12,
//                     childAspectRatio: 0.95),
//                 itemBuilder: (_, i) {
//                   final t = types[i];
//                   final sel = _selected == i;
//                   final color = t['color'] as Color;
//                   return GestureDetector(
//                     onTap: () => setState(() => _selected = i),
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 180),
//                       decoration: BoxDecoration(
//                         color: sel ? color.withOpacity(0.15) : card,
//                         borderRadius: BorderRadius.circular(16),
//                         border: Border.all(
//                             color: sel ? color : Colors.transparent, width: 2),
//                       ),
//                       child: Column(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           Icon(t['icon'] as IconData,
//                               color: sel ? color : t2, size: 32),
//                           const SizedBox(height: 8),
//                           Text(t['name'] as String,
//                               style: TextStyle(
//                                   color: t1,
//                                   fontSize: 12,
//                                   fontWeight: FontWeight.w600),
//                               textAlign: TextAlign.center),
//                         ],
//                       ),
//                     ),
//                   );
//                 },
//               ),
//             ),
//             const SizedBox(height: 10),
//             // Weight input
//             SectionCard(
//               child: Row(children: [
//                 Icon(Icons.scale_rounded, color: AppTheme.primary, size: 22),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: TextField(
//                     style: TextStyle(color: t1),
//                     keyboardType: TextInputType.number,
//                     decoration: InputDecoration(
//                       hintText: 'Approx. Weight (kg)',
//                       hintStyle: TextStyle(color: t2, fontSize: 14),
//                       border: InputBorder.none,
//                       isDense: true,
//                     ),
//                   ),
//                 ),
//               ]),
//             ),
//             const SizedBox(height: 16),
//             OrangeButton(
//               label: 'Continue',
//               onTap: () => Navigator.pushNamed(context, '/route-select'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ─── 4. ROUTE SELECT (City-to-City / Intercity) ───────────────────────────────
// class RouteSelectScreen extends StatefulWidget {
//   const RouteSelectScreen({super.key});
//   @override
//   State<RouteSelectScreen> createState() => _RouteSelectScreenState();
// }
//
// class _RouteSelectScreenState extends State<RouteSelectScreen> {
//   int _routeType = 0; // 0 = City to City, 1 = Intercity
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final divider = theme.dividerColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: AppBar2(title: 'Route Type'),
//       body: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('Choose Route Type',
//                 style: TextStyle(
//                     color: t1, fontSize: 18, fontWeight: FontWeight.w700)),
//             const SizedBox(height: 6),
//             Text('Select how far you want to send',
//                 style: TextStyle(color: t2, fontSize: 13)),
//             const SizedBox(height: 24),
//
//             // Toggle tabs
//             Container(
//               decoration: BoxDecoration(
//                   color: card, borderRadius: BorderRadius.circular(14)),
//               padding: const EdgeInsets.all(4),
//               child: Row(
//                 children: [
//                   _RouteTab(
//                       label: 'City to City',
//                       icon: Icons.location_city_rounded,
//                       selected: _routeType == 0,
//                       onTap: () => setState(() => _routeType = 0)),
//                   const SizedBox(width: 4),
//                   _RouteTab(
//                       label: 'Intercity',
//                       icon: Icons.route_rounded,
//                       selected: _routeType == 1,
//                       onTap: () => setState(() => _routeType = 1)),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 24),
//
//             // Location picker card
//             SectionCard(
//               child: Column(
//                 children: [
//                   // Pickup
//                   GestureDetector(
//                     onTap: () => Navigator.pushNamed(context, '/location-select',
//                         arguments: RouteArgs(isPickup: true)),
//                     child: _LocationPickerRow(
//                       icon: Icons.my_location_rounded,
//                       iconColor: AppTheme.primary,
//                       label: 'Pickup Location',
//                       value: 'Use Current Location',
//                       t1: t1,
//                       t2: t2,
//                     ),
//                   ),
//                   Divider(color: divider, height: 24),
//                   // Drop
//                   GestureDetector(
//                     onTap: () => Navigator.pushNamed(context, '/location-select',
//                         arguments: RouteArgs(isPickup: false)),
//                     child: _LocationPickerRow(
//                       icon: Icons.location_on_rounded,
//                       iconColor: Colors.redAccent,
//                       label: 'Drop Location',
//                       value: 'Where to deliver?',
//                       t1: t1,
//                       t2: t2,
//                     ),
//                   ),
//                   if (_routeType == 1) ...[
//                     Divider(color: divider, height: 24),
//                     _LocationPickerRow(
//                       icon: Icons.location_searching_rounded,
//                       iconColor: Colors.blueAccent,
//                       label: 'Destination City',
//                       value: 'Select city',
//                       t1: t1,
//                       t2: t2,
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//             const SizedBox(height: 16),
//
//             if (_routeType == 1)
//               SectionCard(
//                 child: Row(children: [
//                   Icon(Icons.info_outline_rounded, color: AppTheme.primary),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: Text(
//                         'Intercity delivery may take 1–3 business days depending on distance.',
//                         style: TextStyle(color: t2, fontSize: 13)),
//                   ),
//                 ]),
//               ),
//
//             const Spacer(),
//             OrangeButton(
//               label: 'Confirm Route',
//               onTap: () => Navigator.pushNamed(context, '/schedule'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _RouteTab extends StatelessWidget {
//   final String label;
//   final IconData icon;
//   final bool selected;
//   final VoidCallback onTap;
//   const _RouteTab(
//       {required this.label,
//         required this.icon,
//         required this.selected,
//         required this.onTap});
//
//   @override
//   Widget build(BuildContext context) {
//     final t1 = Theme.of(context).colorScheme.onSurface;
//     return Expanded(
//       child: GestureDetector(
//         onTap: onTap,
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 180),
//           padding: const EdgeInsets.symmetric(vertical: 12),
//           decoration: BoxDecoration(
//             color: selected ? AppTheme.primary : Colors.transparent,
//             borderRadius: BorderRadius.circular(10),
//           ),
//           child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
//             Icon(icon,
//                 color: selected ? Colors.white : t1.withOpacity(0.5),
//                 size: 18),
//             const SizedBox(width: 6),
//             Text(label,
//                 style: TextStyle(
//                     color: selected ? Colors.white : t1.withOpacity(0.5),
//                     fontWeight: FontWeight.w600,
//                     fontSize: 13)),
//           ]),
//         ),
//       ),
//     );
//   }
// }
//
// class _LocationPickerRow extends StatelessWidget {
//   final IconData icon;
//   final Color iconColor;
//   final String label;
//   final String value;
//   final Color t1;
//   final Color t2;
//   const _LocationPickerRow(
//       {required this.icon,
//         required this.iconColor,
//         required this.label,
//         required this.value,
//         required this.t1,
//         required this.t2});
//
//   @override
//   Widget build(BuildContext context) {
//     return Row(children: [
//       Container(
//         padding: const EdgeInsets.all(8),
//         decoration: BoxDecoration(
//             color: iconColor.withOpacity(0.12),
//             borderRadius: BorderRadius.circular(10)),
//         child: Icon(icon, color: iconColor, size: 18),
//       ),
//       const SizedBox(width: 14),
//       Expanded(
//         child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//           Text(label, style: TextStyle(color: t2, fontSize: 12)),
//           const SizedBox(height: 2),
//           Text(value,
//               style: TextStyle(
//                   color: t1, fontWeight: FontWeight.w600, fontSize: 14)),
//         ]),
//       ),
//       Icon(Icons.chevron_right_rounded, color: t2),
//     ]);
//   }
// }
//
// // ─── 5. LOCATION SELECT SCREEN ────────────────────────────────────────────────
// class RouteLocationScreen extends StatefulWidget {
//   final RouteArgs? args;
//   const RouteLocationScreen({super.key, this.args});
//   @override
//   State<RouteLocationScreen> createState() => _RouteLocationScreenState();
// }
//
// class _RouteLocationScreenState extends State<RouteLocationScreen> {
//   final _ctrl = TextEditingController();
//   int _selectedSuggestion = -1;
//
//   final suggestions = [
//     {'name': 'Current Location', 'sub': 'Use GPS location', 'icon': Icons.my_location_rounded},
//     {'name': 'Anna Nagar, Chennai', 'sub': 'Chennai, Tamil Nadu', 'icon': Icons.location_on_rounded},
//     {'name': 'T. Nagar, Chennai', 'sub': 'Chennai, Tamil Nadu', 'icon': Icons.location_on_rounded},
//     {'name': 'Velachery, Chennai', 'sub': 'Chennai, Tamil Nadu', 'icon': Icons.location_on_rounded},
//     {'name': 'OMR, Chennai', 'sub': 'Old Mahabalipuram Road', 'icon': Icons.location_on_rounded},
//     {'name': 'Tambaram', 'sub': 'Chennai, Tamil Nadu', 'icon': Icons.location_on_rounded},
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     final isPickup = widget.args?.isPickup ?? true;
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final divider = theme.dividerColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: AppBar2(title: isPickup ? 'Pickup Location' : 'Drop Location'),
//       body: Column(
//         children: [
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
//             child: Container(
//               decoration: BoxDecoration(
//                   color: card, borderRadius: BorderRadius.circular(14)),
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
//               child: Row(children: [
//                 Icon(Icons.search_rounded, color: t2),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: TextField(
//                     controller: _ctrl,
//                     style: TextStyle(color: t1),
//                     autofocus: true,
//                     decoration: InputDecoration(
//                       hintText: 'Search location...',
//                       hintStyle: TextStyle(color: t2),
//                       border: InputBorder.none,
//                     ),
//                   ),
//                 ),
//                 GestureDetector(
//                   onTap: () => _ctrl.clear(),
//                   child: Icon(Icons.close_rounded, color: t2, size: 20),
//                 ),
//               ]),
//             ),
//           ),
//
//           // Map stub
//           Container(
//             height: 180,
//             margin: const EdgeInsets.symmetric(horizontal: 20),
//             decoration: BoxDecoration(
//                 color: card, borderRadius: BorderRadius.circular(16)),
//             child: Center(
//               child: Column(mainAxisSize: MainAxisSize.min, children: [
//                 Icon(Icons.pin_drop_rounded,
//                     color: isPickup ? AppTheme.primary : Colors.redAccent,
//                     size: 36),
//                 const SizedBox(height: 8),
//                 Text('Tap on map to pin location',
//                     style: TextStyle(color: t2, fontSize: 13)),
//               ]),
//             ),
//           ),
//           const SizedBox(height: 16),
//
//           // Suggestions
//           Expanded(
//             child: ListView.separated(
//               padding: const EdgeInsets.symmetric(horizontal: 20),
//               itemCount: suggestions.length,
//               separatorBuilder: (_, __) =>
//                   Divider(color: divider, height: 1),
//               itemBuilder: (_, i) {
//                 final s = suggestions[i];
//                 final sel = _selectedSuggestion == i;
//                 return ListTile(
//                   contentPadding:
//                   const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
//                   leading: Container(
//                     padding: const EdgeInsets.all(8),
//                     decoration: BoxDecoration(
//                       color: (i == 0 ? AppTheme.primary : Colors.redAccent)
//                           .withOpacity(0.12),
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                     child: Icon(s['icon'] as IconData,
//                         color: i == 0 ? AppTheme.primary : Colors.redAccent,
//                         size: 20),
//                   ),
//                   title: Text(s['name'] as String,
//                       style: TextStyle(
//                           color: t1, fontWeight: FontWeight.w600, fontSize: 14)),
//                   subtitle: Text(s['sub'] as String,
//                       style: TextStyle(color: t2, fontSize: 12)),
//                   trailing: sel
//                       ? const Icon(Icons.check_circle_rounded,
//                       color: AppTheme.primary)
//                       : null,
//                   onTap: () {
//                     setState(() => _selectedSuggestion = i);
//                     Future.delayed(const Duration(milliseconds: 300), () {
//                       Navigator.pop(context);
//                     });
//                   },
//                 );
//               },
//             ),
//           ),
//
//           Padding(
//             padding: const EdgeInsets.all(20),
//             child: OrangeButton(
//               label: 'Confirm Location',
//               onTap: () => Navigator.pop(context),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ─── 6. SCHEDULE SCREEN ───────────────────────────────────────────────────────
// class ScheduleScreen extends StatefulWidget {
//   const ScheduleScreen({super.key});
//   @override
//   State<ScheduleScreen> createState() => _ScheduleScreenState();
// }
//
// class _ScheduleScreenState extends State<ScheduleScreen> {
//   int _sendOption = 0; // 0 = Now, 1 = Later
//   DateTime _selectedDate = DateTime.now().add(const Duration(hours: 2));
//   TimeOfDay _selectedTime = TimeOfDay.now();
//
//   Future<void> _pickDate() async {
//     final d = await showDatePicker(
//       context: context,
//       initialDate: _selectedDate,
//       firstDate: DateTime.now(),
//       lastDate: DateTime.now().add(const Duration(days: 30)),
//       builder: (ctx, child) => Theme(
//         data: Theme.of(ctx).copyWith(
//           colorScheme: const ColorScheme.dark(primary: AppTheme.primary),
//         ),
//         child: child!,
//       ),
//     );
//     if (d != null) setState(() => _selectedDate = d);
//   }
//
//   Future<void> _pickTime() async {
//     final t = await showTimePicker(
//       context: context,
//       initialTime: _selectedTime,
//       builder: (ctx, child) => Theme(
//         data: Theme.of(ctx).copyWith(
//           colorScheme: const ColorScheme.dark(primary: AppTheme.primary),
//         ),
//         child: child!,
//       ),
//     );
//     if (t != null) setState(() => _selectedTime = t);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: AppBar2(title: 'Schedule Pickup'),
//       body: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('When to pickup?',
//                 style: TextStyle(
//                     color: t1, fontSize: 18, fontWeight: FontWeight.w700)),
//             const SizedBox(height: 6),
//             Text('Choose pickup time for your parcel',
//                 style: TextStyle(color: t2, fontSize: 13)),
//             const SizedBox(height: 24),
//
//             // Send Now / Later
//             Row(children: [
//               Expanded(
//                 child: _ScheduleOption(
//                   icon: Icons.flash_on_rounded,
//                   label: 'Send Now',
//                   sub: 'Pick up immediately',
//                   selected: _sendOption == 0,
//                   onTap: () => setState(() => _sendOption = 0),
//                 ),
//               ),
//               const SizedBox(width: 14),
//               Expanded(
//                 child: _ScheduleOption(
//                   icon: Icons.schedule_rounded,
//                   label: 'Schedule',
//                   sub: 'Pick a time',
//                   selected: _sendOption == 1,
//                   onTap: () => setState(() => _sendOption = 1),
//                 ),
//               ),
//             ]),
//
//             if (_sendOption == 1) ...[
//               const SizedBox(height: 24),
//               Text('Select Date & Time',
//                   style: TextStyle(
//                       color: t1, fontSize: 15, fontWeight: FontWeight.w700)),
//               const SizedBox(height: 14),
//
//               // Date picker
//               GestureDetector(
//                 onTap: _pickDate,
//                 child: SectionCard(
//                   child: Row(children: [
//                     Container(
//                       padding: const EdgeInsets.all(10),
//                       decoration: BoxDecoration(
//                           color: AppTheme.primary.withOpacity(0.12),
//                           borderRadius: BorderRadius.circular(10)),
//                       child: const Icon(Icons.calendar_month_rounded,
//                           color: AppTheme.primary, size: 22),
//                     ),
//                     const SizedBox(width: 14),
//                     Expanded(
//                       child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text('Date',
//                                 style: TextStyle(color: t2, fontSize: 12)),
//                             const SizedBox(height: 2),
//                             Text(
//                                 '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
//                                 style: TextStyle(
//                                     color: t1,
//                                     fontWeight: FontWeight.w700,
//                                     fontSize: 15)),
//                           ]),
//                     ),
//                     Icon(Icons.chevron_right_rounded, color: t2),
//                   ]),
//                 ),
//               ),
//               const SizedBox(height: 12),
//
//               // Time picker
//               GestureDetector(
//                 onTap: _pickTime,
//                 child: SectionCard(
//                   child: Row(children: [
//                     Container(
//                       padding: const EdgeInsets.all(10),
//                       decoration: BoxDecoration(
//                           color: Colors.blueAccent.withOpacity(0.12),
//                           borderRadius: BorderRadius.circular(10)),
//                       child: const Icon(Icons.access_time_rounded,
//                           color: Colors.blueAccent, size: 22),
//                     ),
//                     const SizedBox(width: 14),
//                     Expanded(
//                       child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text('Time',
//                                 style: TextStyle(color: t2, fontSize: 12)),
//                             const SizedBox(height: 2),
//                             Text(_selectedTime.format(context),
//                                 style: TextStyle(
//                                     color: t1,
//                                     fontWeight: FontWeight.w700,
//                                     fontSize: 15)),
//                           ]),
//                     ),
//                     Icon(Icons.chevron_right_rounded, color: t2),
//                   ]),
//                 ),
//               ),
//
//               const SizedBox(height: 12),
//               // Quick time slots
//               Text('Quick Select',
//                   style: TextStyle(color: t2, fontSize: 13)),
//               const SizedBox(height: 8),
//               Wrap(spacing: 8, children: [
//                 '30 min',
//                 '1 hour',
//                 '2 hours',
//                 'Tomorrow 9AM',
//               ]
//                   .map((s) => GestureDetector(
//                 onTap: () {},
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                       horizontal: 14, vertical: 8),
//                   decoration: BoxDecoration(
//                       color: card,
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(
//                           color: Theme.of(context).dividerColor)),
//                   child: Text(s,
//                       style: TextStyle(
//                           color: t1,
//                           fontSize: 12,
//                           fontWeight: FontWeight.w600)),
//                 ),
//               ))
//                   .toList()),
//             ],
//
//             const Spacer(),
//             OrangeButton(
//               label: 'Continue',
//               onTap: () => Navigator.pushNamed(context, '/fare'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _ScheduleOption extends StatelessWidget {
//   final IconData icon;
//   final String label;
//   final String sub;
//   final bool selected;
//   final VoidCallback onTap;
//   const _ScheduleOption(
//       {required this.icon,
//         required this.label,
//         required this.sub,
//         required this.selected,
//         required this.onTap});
//
//   @override
//   Widget build(BuildContext context) {
//     final card = Theme.of(context).cardColor;
//     final t1 = Theme.of(context).colorScheme.onSurface;
//     final t2 = Theme.of(context).colorScheme.onSurface.withOpacity(0.5);
//     return GestureDetector(
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 180),
//         padding: const EdgeInsets.all(18),
//         decoration: BoxDecoration(
//           color: selected ? AppTheme.primary.withOpacity(0.1) : card,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(
//               color: selected ? AppTheme.primary : Colors.transparent,
//               width: 2),
//         ),
//         child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//           Icon(icon,
//               color: selected ? AppTheme.primary : t2, size: 28),
//           const SizedBox(height: 10),
//           Text(label,
//               style: TextStyle(
//                   color: t1, fontWeight: FontWeight.w700, fontSize: 14)),
//           const SizedBox(height: 3),
//           Text(sub, style: TextStyle(color: t2, fontSize: 12)),
//         ]),
//       ),
//     );
//   }
// }
//
// // ─── 7. FARE SELECT SCREEN ────────────────────────────────────────────────────
// class FareScreen extends StatefulWidget {
//   const FareScreen({super.key});
//   @override
//   State<FareScreen> createState() => _FareScreenState();
// }
//
// class _FareScreenState extends State<FareScreen> {
//   double _minFare = 80;
//   double _maxFare = 200;
//   double _currentFare = 120;
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: AppBar2(title: 'Set Your Fare'),
//       body: Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('Offer your price',
//                 style: TextStyle(
//                     color: t1, fontSize: 18, fontWeight: FontWeight.w700)),
//             const SizedBox(height: 6),
//             Text(
//                 'Drivers will accept or counter-offer. Set a fair price to get faster response.',
//                 style: TextStyle(color: t2, fontSize: 13)),
//             const SizedBox(height: 30),
//
//             // Price display
//             Center(
//               child: Column(children: [
//                 Text('₹${_currentFare.toStringAsFixed(0)}',
//                     style: TextStyle(
//                         color: AppTheme.primary,
//                         fontSize: 52,
//                         fontWeight: FontWeight.w900)),
//                 Text('Your offer price',
//                     style: TextStyle(color: t2, fontSize: 14)),
//               ]),
//             ),
//             const SizedBox(height: 24),
//
//             // Slider
//             SectionCard(
//               child: Column(children: [
//                 Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Text('Min: ₹${_minFare.toStringAsFixed(0)}',
//                           style: TextStyle(color: t2, fontSize: 12)),
//                       Text('Max: ₹${_maxFare.toStringAsFixed(0)}',
//                           style: TextStyle(color: t2, fontSize: 12)),
//                     ]),
//                 const SizedBox(height: 8),
//                 SliderTheme(
//                   data: SliderThemeData(
//                     activeTrackColor: AppTheme.primary,
//                     inactiveTrackColor: AppTheme.primary.withOpacity(0.2),
//                     thumbColor: AppTheme.primary,
//                     overlayColor: AppTheme.primary.withOpacity(0.15),
//                     thumbShape:
//                     const RoundSliderThumbShape(enabledThumbRadius: 12),
//                   ),
//                   child: Slider(
//                     value: _currentFare,
//                     min: _minFare,
//                     max: _maxFare,
//                     divisions: 24,
//                     onChanged: (v) => setState(() => _currentFare = v),
//                   ),
//                 ),
//               ]),
//             ),
//             const SizedBox(height: 16),
//
//             // Quick fare chips
//             Row(children: [
//               Text('Quick Select', style: TextStyle(color: t2, fontSize: 13)),
//             ]),
//             const SizedBox(height: 10),
//             Wrap(spacing: 10, children: [80, 100, 120, 150, 180, 200]
//                 .map((f) => GestureDetector(
//               onTap: () =>
//                   setState(() => _currentFare = f.toDouble()),
//               child: AnimatedContainer(
//                 duration: const Duration(milliseconds: 150),
//                 padding: const EdgeInsets.symmetric(
//                     horizontal: 16, vertical: 9),
//                 decoration: BoxDecoration(
//                   color: _currentFare == f
//                       ? AppTheme.primary
//                       : card,
//                   borderRadius: BorderRadius.circular(20),
//                   border: Border.all(
//                       color: _currentFare == f
//                           ? AppTheme.primary
//                           : theme.dividerColor),
//                 ),
//                 child: Text('₹$f',
//                     style: TextStyle(
//                         color: _currentFare == f
//                             ? Colors.white
//                             : t1,
//                         fontSize: 13,
//                         fontWeight: FontWeight.w700)),
//               ),
//             ))
//                 .toList()),
//             const SizedBox(height: 16),
//
//             // Trip summary
//             SectionCard(
//               child: Column(children: [
//                 _SummaryRow(label: 'Route', value: 'Anna Nagar → T. Nagar', t1: t1, t2: t2),
//                 const SizedBox(height: 10),
//                 _SummaryRow(label: 'Distance', value: '8.5 km', t1: t1, t2: t2),
//                 const SizedBox(height: 10),
//                 _SummaryRow(label: 'Vehicle', value: 'Bike', t1: t1, t2: t2),
//                 const SizedBox(height: 10),
//                 _SummaryRow(label: 'Parcel Type', value: 'Electronics', t1: t1, t2: t2),
//               ]),
//             ),
//
//             const Spacer(),
//             OrangeButton(
//               label: 'Find Drivers  →',
//               onTap: () => Navigator.pushNamed(context, '/driver-request'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _SummaryRow extends StatelessWidget {
//   final String label;
//   final String value;
//   final Color t1;
//   final Color t2;
//   const _SummaryRow(
//       {required this.label,
//         required this.value,
//         required this.t1,
//         required this.t2});
//
//   @override
//   Widget build(BuildContext context) {
//     return Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(label, style: TextStyle(color: t2, fontSize: 13)),
//           Text(value,
//               style: TextStyle(
//                   color: t1, fontWeight: FontWeight.w600, fontSize: 13)),
//         ]);
//   }
// }
//
// // ─── 8. DRIVER REQUESTING SCREEN ─────────────────────────────────────────────
// class DriverRequestScreen extends StatefulWidget {
//   const DriverRequestScreen({super.key});
//   @override
//   State<DriverRequestScreen> createState() => _DriverRequestScreenState();
// }
//
// class _DriverRequestScreenState extends State<DriverRequestScreen>
//     with TickerProviderStateMixin {
//   late AnimationController _pulseCtrl;
//   late AnimationController _dotCtrl;
//   int _dotCount = 0;
//
//   @override
//   void initState() {
//     super.initState();
//     _pulseCtrl = AnimationController(
//         vsync: this, duration: const Duration(seconds: 2))
//       ..repeat();
//     _dotCtrl = AnimationController(
//         vsync: this, duration: const Duration(milliseconds: 600))
//       ..addStatusListener((s) {
//         if (s == AnimationStatus.completed) {
//           setState(() => _dotCount = (_dotCount + 1) % 4);
//           _dotCtrl.reset();
//           _dotCtrl.forward();
//         }
//       })
//       ..forward();
//
//     // Auto navigate after 5s to simulate drivers arriving
//     Future.delayed(const Duration(seconds: 5), () {
//       if (mounted) Navigator.pushReplacementNamed(context, '/driver-offers');
//     });
//   }
//
//   @override
//   void dispose() {
//     _pulseCtrl.dispose();
//     _dotCtrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//     final dots = '.' * _dotCount;
//
//     return Scaffold(
//       backgroundColor: bg,
//       body: SafeArea(
//         child: Column(
//           children: [
//             // Top cancel
//             Padding(
//               padding:
//               const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text('Finding Driver',
//                       style: TextStyle(
//                           color: t1,
//                           fontWeight: FontWeight.w700,
//                           fontSize: 18)),
//                   TextButton(
//                     onPressed: () =>
//                         Navigator.pushNamed(context, '/cancel-reason'),
//                     child: const Text('Cancel',
//                         style: TextStyle(
//                             color: Colors.redAccent,
//                             fontWeight: FontWeight.w600)),
//                   ),
//                 ],
//               ),
//             ),
//
//             Expanded(
//               child: Center(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     // Pulsing circles
//                     AnimatedBuilder(
//                       animation: _pulseCtrl,
//                       builder: (_, child) {
//                         return Stack(alignment: Alignment.center, children: [
//                           _pulse(_pulseCtrl.value, 120, 0.05),
//                           _pulse((_pulseCtrl.value + 0.3) % 1.0, 100, 0.08),
//                           _pulse((_pulseCtrl.value + 0.6) % 1.0, 80, 0.12),
//                           Container(
//                             width: 80,
//                             height: 80,
//                             decoration: const BoxDecoration(
//                               color: AppTheme.primary,
//                               shape: BoxShape.circle,
//                             ),
//                             child: const Icon(Icons.local_shipping_rounded,
//                                 color: Colors.white, size: 36),
//                           ),
//                         ]);
//                       },
//                     ),
//                     const SizedBox(height: 32),
//                     Text('Searching for drivers$dots',
//                         style: TextStyle(
//                             color: t1,
//                             fontSize: 18,
//                             fontWeight: FontWeight.w700)),
//                     const SizedBox(height: 8),
//                     Text('Please wait while we find nearby drivers',
//                         style: TextStyle(color: t2, fontSize: 13)),
//                     const SizedBox(height: 32),
//
//                     // Info card
//                     Padding(
//                       padding:
//                       const EdgeInsets.symmetric(horizontal: 30),
//                       child: SectionCard(
//                         child: Column(children: [
//                           _SummaryRow(
//                               label: 'Your Offer',
//                               value: '₹120',
//                               t1: t1,
//                               t2: t2),
//                           const SizedBox(height: 10),
//                           _SummaryRow(
//                               label: 'Route',
//                               value: 'Anna Nagar → T. Nagar',
//                               t1: t1,
//                               t2: t2),
//                           const SizedBox(height: 10),
//                           _SummaryRow(
//                               label: 'Vehicle',
//                               value: 'Bike',
//                               t1: t1,
//                               t2: t2),
//                         ]),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//
//             // Bottom bar
//             Container(
//               color: card,
//               padding: const EdgeInsets.all(20),
//               child: Column(children: [
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceAround,
//                   children: [
//                     _StatChip(label: 'Nearby', value: '12 drivers', t1: t1, t2: t2),
//                     Container(width: 1, height: 30, color: Theme.of(context).dividerColor),
//                     _StatChip(label: 'Avg. Response', value: '~2 min', t1: t1, t2: t2),
//                     Container(width: 1, height: 30, color: Theme.of(context).dividerColor),
//                     _StatChip(label: 'Status', value: 'Searching', t1: t1, t2: AppTheme.primary),
//                   ],
//                 ),
//               ]),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _pulse(double t, double maxR, double maxOpacity) {
//     return Container(
//       width: maxR * t * 2,
//       height: maxR * t * 2,
//       decoration: BoxDecoration(
//         shape: BoxShape.circle,
//         color: AppTheme.primary.withOpacity(maxOpacity * (1 - t)),
//       ),
//     );
//   }
// }
//
// class _StatChip extends StatelessWidget {
//   final String label;
//   final String value;
//   final Color t1;
//   final Color t2;
//   const _StatChip(
//       {required this.label,
//         required this.value,
//         required this.t1,
//         required this.t2});
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(children: [
//       Text(value,
//           style: TextStyle(
//               color: t2, fontWeight: FontWeight.w700, fontSize: 13)),
//       const SizedBox(height: 2),
//       Text(label,
//           style: TextStyle(color: t1.withOpacity(0.4), fontSize: 11)),
//     ]);
//   }
// }
//
// // ─── 9. DRIVER OFFERS LIST ────────────────────────────────────────────────────
// class DriverOffersScreen extends StatefulWidget {
//   const DriverOffersScreen({super.key});
//   @override
//   State<DriverOffersScreen> createState() => _DriverOffersScreenState();
// }
//
// class _DriverOffersScreenState extends State<DriverOffersScreen> {
//   final List<DriverOffer> offers = [
//     DriverOffer(name: 'Rajan K.', vehicle: 'Honda Activa · TN09-BX-1234', rating: '4.9', price: '₹115', eta: '3 min', avatar: 'R'),
//     DriverOffer(name: 'Murugan S.', vehicle: 'TVS Jupiter · TN22-CY-5678', rating: '4.7', price: '₹120', eta: '5 min', avatar: 'M'),
//     DriverOffer(name: 'Arun P.', vehicle: 'Bajaj Pulsar · TN01-AB-9900', rating: '4.8', price: '₹130', eta: '7 min', avatar: 'A'),
//     DriverOffer(name: 'Senthil R.', vehicle: 'Hero Splendor · TN05-ZZ-3322', rating: '4.6', price: '₹110', eta: '10 min', avatar: 'S'),
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       body: SafeArea(
//         child: Column(
//           children: [
//             Padding(
//               padding:
//               const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                     Text('Driver Offers',
//                         style: TextStyle(
//                             color: t1,
//                             fontWeight: FontWeight.w800,
//                             fontSize: 20)),
//                     Text('${offers.length} drivers responded',
//                         style: TextStyle(color: t2, fontSize: 13)),
//                   ]),
//                   GestureDetector(
//                     onTap: () =>
//                         Navigator.pushNamed(context, '/cancel-reason'),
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
//                 ],
//               ),
//             ),
//
//             // Trip info strip
//             Container(
//               margin: const EdgeInsets.symmetric(horizontal: 20),
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
//               decoration: BoxDecoration(
//                   color: AppTheme.primary.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(12)),
//               child: Row(children: [
//                 const Icon(Icons.route_rounded,
//                     color: AppTheme.primary, size: 18),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Text('Anna Nagar → T. Nagar  •  Your offer: ₹120',
//                       style: const TextStyle(
//                           color: AppTheme.primary,
//                           fontSize: 12,
//                           fontWeight: FontWeight.w600)),
//                 ),
//               ]),
//             ),
//             const SizedBox(height: 14),
//
//             Expanded(
//               child: offers.isEmpty
//                   ? Center(
//                 child: Column(mainAxisSize: MainAxisSize.min, children: [
//                   Icon(Icons.search_off_rounded,
//                       color: t2, size: 48),
//                   const SizedBox(height: 12),
//                   Text('No offers yet',
//                       style: TextStyle(color: t1, fontSize: 16)),
//                   Text('Drivers are still responding...',
//                       style: TextStyle(color: t2, fontSize: 13)),
//                 ]),
//               )
//                   : ListView.separated(
//                 padding: const EdgeInsets.symmetric(horizontal: 20),
//                 itemCount: offers.length,
//                 separatorBuilder: (_, __) =>
//                 const SizedBox(height: 12),
//                 itemBuilder: (_, i) {
//                   final o = offers[i];
//                   return _DriverOfferCard(
//                     offer: o,
//                     onAccept: () {
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         SnackBar(
//                           content: Text(
//                               'Accepted ${o.name}! Driver is on the way.',
//                               style: const TextStyle(
//                                   fontWeight: FontWeight.w600)),
//                           backgroundColor: Colors.green,
//                           behavior: SnackBarBehavior.floating,
//                           shape: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(12)),
//                         ),
//                       );
//                       setState(() => offers.clear());
//                     },
//                     onDecline: () => setState(() => offers.removeAt(i)),
//                     t1: t1,
//                     t2: t2,
//                     card: card,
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
// class _DriverOfferCard extends StatelessWidget {
//   final DriverOffer offer;
//   final VoidCallback onAccept;
//   final VoidCallback onDecline;
//   final Color t1;
//   final Color t2;
//   final Color card;
//   const _DriverOfferCard(
//       {required this.offer,
//         required this.onAccept,
//         required this.onDecline,
//         required this.t1,
//         required this.t2,
//         required this.card});
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//           color: card, borderRadius: BorderRadius.circular(18)),
//       child: Column(
//         children: [
//           Row(children: [
//             // Avatar
//             CircleAvatar(
//               radius: 24,
//               backgroundColor: AppTheme.primary.withOpacity(0.15),
//               child: Text(offer.avatar,
//                   style: const TextStyle(
//                       color: AppTheme.primary,
//                       fontWeight: FontWeight.w800,
//                       fontSize: 18)),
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
//                         style: TextStyle(color: t2, fontSize: 12)),
//                   ]),
//             ),
//             Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
//               Text(offer.price,
//                   style: const TextStyle(
//                       color: AppTheme.primary,
//                       fontWeight: FontWeight.w800,
//                       fontSize: 18)),
//               Text('ETA: ${offer.eta}',
//                   style: TextStyle(color: t2, fontSize: 11)),
//             ]),
//           ]),
//           const SizedBox(height: 12),
//           // Rating bar
//           Row(children: [
//             const Icon(Icons.star_rounded,
//                 color: Colors.amber, size: 16),
//             const SizedBox(width: 4),
//             Text(offer.rating,
//                 style: TextStyle(
//                     color: t1, fontWeight: FontWeight.w600, fontSize: 13)),
//             const SizedBox(width: 6),
//             Text('Rating', style: TextStyle(color: t2, fontSize: 12)),
//             const Spacer(),
//             Icon(Icons.directions_bike_rounded, color: t2, size: 16),
//             const SizedBox(width: 4),
//             Text('Bike', style: TextStyle(color: t2, fontSize: 12)),
//           ]),
//           const SizedBox(height: 14),
//           // Buttons
//           Row(children: [
//             Expanded(
//               child: GestureDetector(
//                 onTap: onDecline,
//                 child: Container(
//                   height: 44,
//                   decoration: BoxDecoration(
//                     border: Border.all(
//                         color: Theme.of(context).dividerColor, width: 1.5),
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
//             Expanded(
//               flex: 2,
//               child: GestureDetector(
//                 onTap: onAccept,
//                 child: Container(
//                   height: 44,
//                   decoration: BoxDecoration(
//                     color: AppTheme.primary,
//                     borderRadius: BorderRadius.circular(12),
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
//
// // ─── 10. CANCEL REASON SCREEN ─────────────────────────────────────────────────
// class CancelReasonScreen extends StatefulWidget {
//   const CancelReasonScreen({super.key});
//   @override
//   State<CancelReasonScreen> createState() => _CancelReasonScreenState();
// }
//
// class _CancelReasonScreenState extends State<CancelReasonScreen> {
//   int _selected = -1;
//   final _ctrl = TextEditingController();
//
//   final reasons = [
//     'Changed my mind',
//     'Driver is taking too long',
//     'Found another delivery option',
//     'Wrong pickup/drop location entered',
//     'Price too high',
//     'Emergency / urgent change of plans',
//     'Other reason',
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final bg = theme.scaffoldBackgroundColor;
//     final card = theme.cardColor;
//     final divider = theme.dividerColor;
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: AppBar2(title: 'Cancel Request'),
//       body: Column(
//         children: [
//           Expanded(
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(20),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Warning banner
//                   Container(
//                     padding: const EdgeInsets.all(14),
//                     decoration: BoxDecoration(
//                         color: Colors.redAccent.withOpacity(0.1),
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(
//                             color: Colors.redAccent.withOpacity(0.3))),
//                     child: Row(children: [
//                       const Icon(Icons.warning_amber_rounded,
//                           color: Colors.redAccent, size: 20),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Text(
//                             'Cancelling too often may affect your account standing.',
//                             style: TextStyle(
//                                 color: Colors.redAccent.withOpacity(0.85),
//                                 fontSize: 12)),
//                       ),
//                     ]),
//                   ),
//                   const SizedBox(height: 20),
//
//                   Text('Why are you cancelling?',
//                       style: TextStyle(
//                           color: t1,
//                           fontSize: 16,
//                           fontWeight: FontWeight.w700)),
//                   const SizedBox(height: 14),
//
//                   SectionCard(
//                     padding: EdgeInsets.zero,
//                     child: ListView.separated(
//                       shrinkWrap: true,
//                       physics: const NeverScrollableScrollPhysics(),
//                       itemCount: reasons.length,
//                       separatorBuilder: (_, __) =>
//                           Divider(color: divider, height: 1),
//                       itemBuilder: (_, i) {
//                         final sel = _selected == i;
//                         return ListTile(
//                           onTap: () => setState(() => _selected = i),
//                           title: Text(reasons[i],
//                               style: TextStyle(
//                                   color: t1,
//                                   fontSize: 14,
//                                   fontWeight: FontWeight.w500)),
//                           trailing: AnimatedContainer(
//                             duration: const Duration(milliseconds: 150),
//                             width: 22,
//                             height: 22,
//                             decoration: BoxDecoration(
//                               shape: BoxShape.circle,
//                               color: sel
//                                   ? AppTheme.primary
//                                   : Colors.transparent,
//                               border: Border.all(
//                                   color: sel ? AppTheme.primary : divider,
//                                   width: 2),
//                             ),
//                             child: sel
//                                 ? const Icon(Icons.check,
//                                 color: Colors.white, size: 14)
//                                 : null,
//                           ),
//                         );
//                       },
//                     ),
//                   ),
//
//                   if (_selected == reasons.length - 1) ...[
//                     const SizedBox(height: 14),
//                     SectionCard(
//                       child: TextField(
//                         controller: _ctrl,
//                         maxLines: 3,
//                         style: TextStyle(color: t1),
//                         decoration: InputDecoration(
//                           hintText: 'Tell us more...',
//                           hintStyle: TextStyle(color: t2),
//                           border: InputBorder.none,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(20),
//             child: Column(children: [
//               SizedBox(
//                 width: double.infinity,
//                 height: 54,
//                 child: ElevatedButton(
//                   onPressed: _selected == -1
//                       ? null
//                       : () {
//                     // Pop back to home
//                     Navigator.pushNamedAndRemoveUntil(
//                         context, '/', (r) => false);
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       SnackBar(
//                         content: const Text(
//                             'Parcel request cancelled.',
//                             style: TextStyle(
//                                 fontWeight: FontWeight.w600)),
//                         backgroundColor: Colors.redAccent,
//                         behavior: SnackBarBehavior.floating,
//                         shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12)),
//                       ),
//                     );
//                   },
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.redAccent,
//                     disabledBackgroundColor: Colors.redAccent.withOpacity(0.3),
//                     foregroundColor: Colors.white,
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(14)),
//                     elevation: 0,
//                   ),
//                   child: const Text('Confirm Cancellation',
//                       style: TextStyle(
//                           fontSize: 16, fontWeight: FontWeight.w700)),
//                 ),
//               ),
//               const SizedBox(height: 10),
//               TextButton(
//                 onPressed: () => Navigator.pop(context),
//                 child: const Text('Go Back',
//                     style: TextStyle(color: AppTheme.primary)),
//               ),
//             ]),
//           ),
//         ],
//       ),
//     );
//   }
// }