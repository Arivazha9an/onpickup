// import 'dart:ui';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:get/get.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
// import 'package:loading_animation_widget/loading_animation_widget.dart';
// import 'package:onpick/const/colors.dart';
// import 'package:onpick/customer/controller/ride/controller/whare_to_controller.dart';
// import 'package:onpick/services/places_services.dart';
// import '../../../const/themes.dart';
// import '../../../utils/toast.dart';
// import 'map_picker.dart';
// import 'plyline.dart';
//
// class WhereToScreen extends StatefulWidget {
//   const WhereToScreen({super.key});
//
//   @override
//   State<WhereToScreen> createState() => _WhereToScreenState();
// }
//
// class _WhereToScreenState extends State<WhereToScreen>
//     with TickerProviderStateMixin {
//   // ── Business logic (untouched) ─────────────────────────────────────────
//   final LocationController c = Get.put(LocationController());
//   final TextEditingController pickupCtrl = TextEditingController();
//   final TextEditingController dropCtrl = TextEditingController();
//   final ThemeController themeC  = Get.find<ThemeController>();
//
//   List suggestions = [];
//   bool isLoading = false;
//   bool isPickupActive = true;
//
//   @override
//   void initState() {
//     super.initState();
//     pickupCtrl.text = c.pickupAddress.value;
//     ever(c.pickupAddress, (v) => pickupCtrl.text = v);
//     ever(c.dropAddress, (v) => dropCtrl.text = v);
//
//     // UI animations
//     _entryCtrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 600),
//     )..forward();
//     _entryFade = CurvedAnimation(
//       parent: _entryCtrl,
//       curve: Curves.easeOutCubic,
//     );
//     _entrySlide = Tween<Offset>(
//       begin: const Offset(0, 0.06),
//       end: Offset.zero,
//     ).animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
//
//     _pickupFocus.addListener(() => setState(() {}));
//     _dropFocus.addListener(() => setState(() {}));
//   }
//
//   void searchPlaces(String value, bool pickup) async {
//     if (value.length < 2) {
//       setState(() => suggestions = []);
//       return;
//     }
//     isPickupActive = pickup;
//     setState(() => isLoading = true);
//     suggestions = await PlacesService.getSuggestions(value);
//     setState(() => isLoading = false);
//   }
//
//   Future<void> selectPlace(String placeId, String description) async {
//     final details = await PlacesService.getPlaceDetails(placeId);
//     final loc = details["geometry"]["location"];
//     final latLng = LatLng(loc["lat"], loc["lng"]);
//     if (isPickupActive) {
//       c.setPickup(description, latLng);
//     } else {
//       c.setDrop(description, latLng);
//     }
//     setState(() => suggestions = []);
//   }
//   // ──────────────────────────────────────────────────────────────────────
//
//   // ── UI state ───────────────────────────────────────────────────────────
//   late AnimationController _entryCtrl;
//   late Animation<double> _entryFade;
//   late Animation<Offset> _entrySlide;
//
//   final FocusNode _pickupFocus = FocusNode();
//   final FocusNode _dropFocus = FocusNode();
//
//   @override
//   void dispose() {
//     _entryCtrl.dispose();
//     _pickupFocus.dispose();
//     _dropFocus.dispose();
//     pickupCtrl.dispose();
//     dropCtrl.dispose();
//     super.dispose();
//   }
//
//   // ── Palette (InDrive-inspired: near-black + lime accent) ───────────────
//   static const Color _bg = Color(0xFF0E0F11);
//   static const Color _surface = Color(0xFF17181C);
//   static const Color _surfaceAlt = Color(0xFF1E2026);
//   static const Color _border = Color(0xFF2A2C33);
//   static const Color _accent = Color(0xFFCAF23C); // InDrive lime-green
//
//   @override
//   Widget build(BuildContext context) {
//     final h = MediaQuery.of(context).size.height;
//     final w = MediaQuery.of(context).size.width;
//     final bottom = MediaQuery.of(context).viewInsets.bottom;
//     final theme   = Theme.of(context);
//     final bg      = theme.scaffoldBackgroundColor;
//     final card    = theme.cardColor;
//     final divider = theme.dividerColor;
//     final t1      = theme.colorScheme.onSurface;
//     final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
//
//     return AnnotatedRegion<SystemUiOverlayStyle>(
//       value: SystemUiOverlayStyle.light,
//       child: Scaffold(
//         backgroundColor: bg,
//         body: FadeTransition(
//           opacity: _entryFade,
//           child: SlideTransition(
//             position: _entrySlide,
//             child: Column(
//               children: [
//                 // ── Header ───────────────────────────────────────────────
//                 _Header(accent: _accent, bg: bg, surface: _surface),
//
//                 // ── Input card ───────────────────────────────────────────
//                 Padding(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 16,
//                     vertical: 8,
//                   ),
//                   child: _InputCard(
//                     pickupCtrl: pickupCtrl,
//                     dropCtrl: dropCtrl,
//                     pickupFocus: _pickupFocus,
//                     dropFocus: _dropFocus,
//                     onPickupChanged: (v) => searchPlaces(v, true),
//                     onDropChanged: (v) => searchPlaces(v, false),
//                     onPickupTap: () {
//                       pickupCtrl.clear();
//                       setState(() {
//                         suggestions = [];
//                         isPickupActive = true;
//                       });
//                     },
//                     onDropTap: () {
//                       dropCtrl.clear();
//                       setState(() {
//                         suggestions = [];
//                         isPickupActive = false;
//                       });
//                     },
//                     accent: _accent,
//                     surface: _surface,
//                     surfaceAlt: _surfaceAlt,
//                     border: _border,
//                     textPrimary: t1,
//                     textSecondary: t2,
//                   ),
//                 ),
//
//                 // ── Suggestions / content ────────────────────────────────
//                 Expanded(
//                   child: _SuggestionsArea(
//                     isLoading: isLoading,
//                     suggestions: suggestions,
//                     isPickupActive: isPickupActive,
//                     onSelectPlace: selectPlace,
//                     onMapPick: () =>
//                         Get.to(() => MapPickScreen(isPickup: isPickupActive)),
//                     accent: _accent,
//                     surface: _surface,
//                     surfaceAlt: _surfaceAlt,
//                     border: divider,
//                     divider: divider,
//                     textPrimary: t1,
//                     textSecondary: t2,
//                     bg: bg,
//                   ),
//                 ),
//
//                 // ── Confirm button ───────────────────────────────────────
//                 _ConfirmButton(
//                   h: h,
//                   accent: kPrimaryColor,
//                   accentDim: kPrimaryColor.withOpacity(0.8),
//                   bg: bg,
//                   surface: _surface,
//                   onTap: () {
//                     if (c.pickupLatLng.value == null ||
//                         c.dropLatLng.value == null) {
//                       showAppToast("Select pickup and drop location");
//                       return;
//                     }
//                     Get.to(
//                       () => Routes(
//                         pickupLatLng: c.pickupLatLng.value!,
//                         dropLatLng: c.dropLatLng.value!,
//                         pickupAddress: c.pickupAddress.value,
//                         dropAddress: c.dropAddress.value,
//                       ),
//                     );
//                   },
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // HEADER
// // ─────────────────────────────────────────────────────────────────────────────
// class _Header extends StatelessWidget {
//   final Color accent, bg, surface;
//   const _Header({
//     required this.accent,
//     required this.bg,
//     required this.surface,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       color: bg,
//       padding: EdgeInsets.only(
//         top: MediaQuery.of(context).padding.top + 8,
//         left: 8,
//         right: 16,
//         bottom: 12,
//       ),
//       child: Row(
//         children: [
//           // Back button
//           _PressableIcon(
//             icon: Icons.arrow_back_ios_new_rounded,
//             onTap: () => Get.back(),
//             bg: surface,
//             color: Colors.white,
//           ),
//           const SizedBox(width: 12),
//           // Title
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 "Plan your ride",
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 18,
//                   fontWeight: FontWeight.w800,
//                   letterSpacing: -0.4,
//                 ),
//               ),
//               Text(
//                 "Where would you like to go?",
//                 style: TextStyle(
//                   color: const Color(0xFF8A8D97),
//                   fontSize: 12,
//                   fontWeight: FontWeight.w400,
//                 ),
//               ),
//             ],
//           ),
//           const Spacer(),
//         ],
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // INPUT CARD
// // ─────────────────────────────────────────────────────────────────────────────
// class _InputCard extends StatelessWidget {
//   final TextEditingController pickupCtrl, dropCtrl;
//   final FocusNode pickupFocus, dropFocus;
//   final ValueChanged<String> onPickupChanged, onDropChanged;
//   final VoidCallback onPickupTap, onDropTap;
//   final Color accent, surface, surfaceAlt, border, textPrimary, textSecondary;
//
//   const _InputCard({
//     required this.pickupCtrl,
//     required this.dropCtrl,
//     required this.pickupFocus,
//     required this.dropFocus,
//     required this.onPickupChanged,
//     required this.onDropChanged,
//     required this.onPickupTap,
//     required this.onDropTap,
//     required this.accent,
//     required this.surface,
//     required this.surfaceAlt,
//     required this.border,
//     required this.textPrimary,
//     required this.textSecondary,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: BoxDecoration(
//         color: surface,
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: border),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.4),
//             blurRadius: 24,
//             offset: const Offset(0, 8),
//           ),
//         ],
//       ),
//       padding: const EdgeInsets.all(16),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // ── Route line indicator ───────────────────────────────────
//           Padding(
//             padding: const EdgeInsets.only(top: 14, bottom: 14),
//             child: Column(
//               children: [
//                 // Pickup dot
//                 Container(
//                   width: 12,
//                   height: 12,
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     color: accent,
//                     boxShadow: [
//                       BoxShadow(color: accent.withOpacity(0.5), blurRadius: 8),
//                     ],
//                   ),
//                 ),
//                 // Dashed line
//                 ...List.generate(
//                   5,
//                   (i) => Padding(
//                     padding: const EdgeInsets.symmetric(vertical: 2),
//                     child: Container(width: 1.5, height: 5, color: border),
//                   ),
//                 ),
//                 // Drop pin
//                 Icon(
//                   Icons.location_on_rounded,
//                   color: const Color(0xFFFF5C5C),
//                   size: 18,
//                 ),
//               ],
//             ),
//           ),
//           const SizedBox(width: 14),
//           // ── Fields ─────────────────────────────────────────────────
//           Expanded(
//             child: Column(
//               children: [
//                 // Pickup
//                 _FieldBox(
//                   controller: pickupCtrl,
//                   focusNode: pickupFocus,
//                   hint: "Pickup location",
//                   onTap: onPickupTap,
//                   onChanged: onPickupChanged,
//                   accent: accent,
//                   surfaceAlt: surfaceAlt,
//                   border: border,
//                   textPrimary: textPrimary,
//                   textSecondary: textSecondary,
//                   isActive: pickupFocus.hasFocus,
//                 ),
//                 const SizedBox(height: 8),
//                 // Drop
//                 _FieldBox(
//                   controller: dropCtrl,
//                   focusNode: dropFocus,
//                   hint: "Where to?",
//                   onTap: onDropTap,
//                   onChanged: onDropChanged,
//                   accent: const Color(0xFFFF5C5C),
//                   surfaceAlt: surfaceAlt,
//                   border: border,
//                   textPrimary: textPrimary,
//                   textSecondary: textSecondary,
//                   isActive: dropFocus.hasFocus,
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _FieldBox extends StatelessWidget {
//   final TextEditingController controller;
//   final FocusNode focusNode;
//   final String hint;
//   final VoidCallback onTap;
//   final ValueChanged<String> onChanged;
//   final Color accent, surfaceAlt, border, textPrimary, textSecondary;
//   final bool isActive;
//
//   const _FieldBox({
//     required this.controller,
//     required this.focusNode,
//     required this.hint,
//     required this.onTap,
//     required this.onChanged,
//     required this.accent,
//     required this.surfaceAlt,
//     required this.border,
//     required this.textPrimary,
//     required this.textSecondary,
//     required this.isActive,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 200),
//       decoration: BoxDecoration(
//         color: surfaceAlt,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(
//           color: isActive ? accent.withOpacity(0.6) : border,
//           width: isActive ? 1.5 : 1,
//         ),
//         boxShadow: isActive
//             ? [
//                 BoxShadow(
//                   color: accent.withOpacity(0.08),
//                   blurRadius: 12,
//                   spreadRadius: 2,
//                 ),
//               ]
//             : [],
//       ),
//       child: TextField(
//         controller: controller,
//         focusNode: focusNode,
//         onTap: onTap,
//         onChanged: onChanged,
//         style: TextStyle(
//           color: textPrimary,
//           fontSize: 14,
//           fontWeight: FontWeight.w500,
//         ),
//         decoration: InputDecoration(
//           hintText: hint,
//           hintStyle: TextStyle(
//             color: textSecondary,
//             fontSize: 14,
//             fontWeight: FontWeight.w400,
//           ),
//           contentPadding: const EdgeInsets.symmetric(
//             horizontal: 14,
//             vertical: 14,
//           ),
//           border: InputBorder.none,
//           suffixIcon: controller.text.isNotEmpty
//               ? GestureDetector(
//                   onTap: () {
//                     controller.clear();
//                     onTap();
//                   },
//                   child: Icon(
//                     Icons.close_rounded,
//                     color: textSecondary,
//                     size: 16,
//                   ),
//                 )
//               : null,
//         ),
//         cursorColor: accent,
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // SUGGESTIONS AREA
// // ─────────────────────────────────────────────────────────────────────────────
// class _SuggestionsArea extends StatelessWidget {
//   final bool isLoading;
//   final List suggestions;
//   final bool isPickupActive;
//   final Future<void> Function(String, String) onSelectPlace;
//   final VoidCallback onMapPick;
//   final Color accent,
//       surface,
//       surfaceAlt,
//       border,
//       divider,
//       textPrimary,
//       textSecondary,
//       bg;
//
//   const _SuggestionsArea({
//     required this.isLoading,
//     required this.suggestions,
//     required this.isPickupActive,
//     required this.onSelectPlace,
//     required this.onMapPick,
//     required this.accent,
//     required this.surface,
//     required this.surfaceAlt,
//     required this.border,
//     required this.divider,
//     required this.textPrimary,
//     required this.textSecondary,
//     required this.bg,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     if (isLoading) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             LoadingAnimationWidget.staggeredDotsWave(color: accent, size: 48),
//             const SizedBox(height: 12),
//             Text(
//               "Searching places…",
//               style: TextStyle(
//                 color: textSecondary,
//                 fontSize: 13,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//           ],
//         ),
//       );
//     }
//
//     if (suggestions.isNotEmpty) {
//       return Padding(
//         padding: const EdgeInsets.symmetric(horizontal: 16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const SizedBox(height: 4),
//             Padding(
//               padding: const EdgeInsets.only(left: 4, bottom: 8),
//               child: Text(
//                 "Results",
//                 style: TextStyle(
//                   color: textSecondary,
//                   fontSize: 11,
//                   fontWeight: FontWeight.w600,
//                   letterSpacing: 0.8,
//                 ),
//               ),
//             ),
//             Expanded(
//               child: Container(
//                 decoration: BoxDecoration(
//                   color: surface,
//                   borderRadius: BorderRadius.circular(16),
//                   border: Border.all(color: border),
//                 ),
//                 clipBehavior: Clip.antiAlias,
//                 child: ListView.separated(
//                   padding: EdgeInsets.zero,
//                   itemCount: suggestions.length + 1,
//                   separatorBuilder: (_, __) =>
//                       Divider(color: divider, height: 1, indent: 56),
//                   itemBuilder: (context, index) {
//                     if (index == 0) {
//                       return _SuggestionTile(
//                         icon: Icons.map_outlined,
//                         iconBg: accent.withOpacity(0.15),
//                         iconColor: accent,
//                         title: "Select on map",
//                         subtitle: "Tap to choose manually",
//                         textPrimary: textPrimary,
//                         textSecondary: textSecondary,
//                         onTap: onMapPick,
//                       );
//                     }
//                     final item = suggestions[index - 1];
//                     final desc = item["description"] as String;
//                     final parts = desc.split(",");
//                     return _SuggestionTile(
//                       icon: Icons.location_on_rounded,
//                       iconBg: const Color(0xFFFF5C5C).withOpacity(0.12),
//                       iconColor: const Color(0xFFFF5C5C),
//                       title: parts.first.trim(),
//                       subtitle: parts.length > 1
//                           ? parts.skip(1).join(",").trim()
//                           : "",
//                       textPrimary: textPrimary,
//                       textSecondary: textSecondary,
//                       onTap: () =>
//                           onSelectPlace(item["place_id"], item["description"]),
//                     );
//                   },
//                 ),
//               ),
//             ),
//           ],
//         ),
//       );
//     }
//
//     // Empty state — show quick-pick categories
//     return _EmptyState(
//       accent: accent,
//       surface: surface,
//       surfaceAlt: surfaceAlt,
//       border: border,
//       divider: divider,
//       textPrimary: textPrimary,
//       textSecondary: textSecondary,
//       onMapPick: onMapPick,
//     );
//   }
// }
//
// class _SuggestionTile extends StatefulWidget {
//   final IconData icon;
//   final Color iconBg, iconColor, textPrimary, textSecondary;
//   final String title, subtitle;
//   final VoidCallback onTap;
//
//   const _SuggestionTile({
//     required this.icon,
//     required this.iconBg,
//     required this.iconColor,
//     required this.title,
//     required this.subtitle,
//     required this.textPrimary,
//     required this.textSecondary,
//     required this.onTap,
//   });
//
//   @override
//   State<_SuggestionTile> createState() => _SuggestionTileState();
// }
//
// class _SuggestionTileState extends State<_SuggestionTile> {
//   bool _pressed = false;
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTapDown: (_) => setState(() => _pressed = true),
//       onTapUp: (_) {
//         setState(() => _pressed = false);
//         HapticFeedback.selectionClick();
//         widget.onTap();
//       },
//       onTapCancel: () => setState(() => _pressed = false),
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 100),
//         color: _pressed ? Colors.white.withOpacity(0.04) : Colors.transparent,
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//         child: Row(
//           children: [
//             Container(
//               width: 38,
//               height: 38,
//               decoration: BoxDecoration(
//                 color: widget.iconBg,
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: Icon(widget.icon, color: widget.iconColor, size: 18),
//             ),
//             const SizedBox(width: 14),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     widget.title,
//                     style: TextStyle(
//                       color: widget.textPrimary,
//                       fontSize: 14,
//                       fontWeight: FontWeight.w600,
//                     ),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                   if (widget.subtitle.isNotEmpty) ...[
//                     const SizedBox(height: 2),
//                     Text(
//                       widget.subtitle,
//                       style: TextStyle(
//                         color: widget.textSecondary,
//                         fontSize: 11,
//                         fontWeight: FontWeight.w400,
//                       ),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//             Icon(
//               Icons.north_west_rounded,
//               color: widget.textSecondary,
//               size: 14,
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // EMPTY STATE
// // ─────────────────────────────────────────────────────────────────────────────
// class _EmptyState extends StatelessWidget {
//   final Color accent,
//       surface,
//       surfaceAlt,
//       border,
//       divider,
//       textPrimary,
//       textSecondary;
//   final VoidCallback onMapPick;
//
//   const _EmptyState({
//     required this.accent,
//     required this.surface,
//     required this.surfaceAlt,
//     required this.border,
//     required this.divider,
//     required this.textPrimary,
//     required this.textSecondary,
//     required this.onMapPick,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return SingleChildScrollView(
//       padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Quick actions row
//           Row(
//             children: [
//               Expanded(
//                 child: _QuickActionCard(
//                   icon: Icons.map_outlined,
//                   label: "Pick on map",
//                   accent: accent,
//                   surface: surface,
//                   border: border,
//                   textPrimary: textPrimary,
//                   textSecondary: textSecondary,
//                   onTap: onMapPick,
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _QuickActionCard(
//                   icon: Icons.home_rounded,
//                   label: "Set home",
//                   accent: const Color(0xFF5C9EFF),
//                   surface: surface,
//                   border: border,
//                   textPrimary: textPrimary,
//                   textSecondary: textSecondary,
//                   onTap: () {},
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _QuickActionCard(
//                   icon: Icons.work_rounded,
//                   label: "Set work",
//                   accent: const Color(0xFFFF9F43),
//                   surface: surface,
//                   border: border,
//                   textPrimary: textPrimary,
//                   textSecondary: textSecondary,
//                   onTap: () {},
//                 ),
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 20),
//
//           // Recent section placeholder label
//           Row(
//             children: [
//               Icon(Icons.history_rounded, color: textSecondary, size: 14),
//               const SizedBox(width: 6),
//               Text(
//                 "Recent searches",
//                 style: TextStyle(
//                   color: textSecondary,
//                   fontSize: 11,
//                   fontWeight: FontWeight.w600,
//                   letterSpacing: 0.8,
//                 ),
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 10),
//
//           // Recent items skeleton / placeholder rows
//           Container(
//             decoration: BoxDecoration(
//               color: surface,
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: border),
//             ),
//             child: Column(
//               children: [
//                 _RecentRow(
//                   icon: Icons.home_rounded,
//                   label: "Home",
//                   sublabel: "Saved location",
//                   accent: const Color(0xFF5C9EFF),
//                   textPrimary: textPrimary,
//                   textSecondary: textSecondary,
//                   divider: divider,
//                   showDivider: true,
//                 ),
//                 _RecentRow(
//                   icon: Icons.work_rounded,
//                   label: "Work",
//                   sublabel: "Saved location",
//                   accent: const Color(0xFFFF9F43),
//                   textPrimary: textPrimary,
//                   textSecondary: textSecondary,
//                   divider: divider,
//                   showDivider: false,
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _QuickActionCard extends StatefulWidget {
//   final IconData icon;
//   final String label;
//   final Color accent, surface, border, textPrimary, textSecondary;
//   final VoidCallback onTap;
//
//   const _QuickActionCard({
//     required this.icon,
//     required this.label,
//     required this.accent,
//     required this.surface,
//     required this.border,
//     required this.textPrimary,
//     required this.textSecondary,
//     required this.onTap,
//   });
//
//   @override
//   State<_QuickActionCard> createState() => _QuickActionCardState();
// }
//
// class _QuickActionCardState extends State<_QuickActionCard> {
//   bool _pressed = false;
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTapDown: (_) => setState(() => _pressed = true),
//       onTapUp: (_) {
//         setState(() => _pressed = false);
//         HapticFeedback.lightImpact();
//         widget.onTap();
//       },
//       onTapCancel: () => setState(() => _pressed = false),
//       child: AnimatedScale(
//         scale: _pressed ? 0.96 : 1.0,
//         duration: const Duration(milliseconds: 100),
//         child: Container(
//           padding: const EdgeInsets.symmetric(vertical: 14),
//           decoration: BoxDecoration(
//             color: widget.surface,
//             borderRadius: BorderRadius.circular(14),
//             border: Border.all(color: widget.border),
//           ),
//           child: Column(
//             children: [
//               Container(
//                 width: 38,
//                 height: 38,
//                 decoration: BoxDecoration(
//                   color: widget.accent.withOpacity(0.12),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Icon(widget.icon, color: widget.accent, size: 18),
//               ),
//               const SizedBox(height: 8),
//               Text(
//                 widget.label,
//                 style: TextStyle(
//                   color: widget.textPrimary,
//                   fontSize: 11,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// class _RecentRow extends StatelessWidget {
//   final IconData icon;
//   final String label, sublabel;
//   final Color accent, textPrimary, textSecondary, divider;
//   final bool showDivider;
//
//   const _RecentRow({
//     required this.icon,
//     required this.label,
//     required this.sublabel,
//     required this.accent,
//     required this.textPrimary,
//     required this.textSecondary,
//     required this.divider,
//     required this.showDivider,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//           child: Row(
//             children: [
//               Container(
//                 width: 38,
//                 height: 38,
//                 decoration: BoxDecoration(
//                   color: accent.withOpacity(0.12),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Icon(icon, color: accent, size: 18),
//               ),
//               const SizedBox(width: 14),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       label,
//                       style: TextStyle(
//                         color: textPrimary,
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                     Text(
//                       sublabel,
//                       style: TextStyle(color: textSecondary, fontSize: 11),
//                     ),
//                   ],
//                 ),
//               ),
//               Icon(Icons.chevron_right_rounded, color: textSecondary, size: 18),
//             ],
//           ),
//         ),
//         if (showDivider) Divider(color: divider, height: 1, indent: 68),
//       ],
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // CONFIRM BUTTON
// // ─────────────────────────────────────────────────────────────────────────────
// class _ConfirmButton extends StatefulWidget {
//   final double h;
//   final Color accent, accentDim, bg, surface;
//   final VoidCallback onTap;
//
//   const _ConfirmButton({
//     required this.h,
//     required this.accent,
//     required this.accentDim,
//     required this.bg,
//     required this.surface,
//     required this.onTap,
//   });
//
//   @override
//   State<_ConfirmButton> createState() => _ConfirmButtonState();
// }
//
// class _ConfirmButtonState extends State<_ConfirmButton> {
//   bool _pressed = false;
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       color: widget.bg,
//       padding: EdgeInsets.fromLTRB(
//         16,
//         10,
//         16,
//         MediaQuery.of(context).padding.bottom + 16,
//       ),
//       child: GestureDetector(
//         onTapDown: (_) => setState(() => _pressed = true),
//         onTapUp: (_) {
//           setState(() => _pressed = false);
//           HapticFeedback.mediumImpact();
//           widget.onTap();
//         },
//         onTapCancel: () => setState(() => _pressed = false),
//         child: AnimatedScale(
//           scale: _pressed ? 0.97 : 1.0,
//           duration: const Duration(milliseconds: 100),
//           child: Container(
//             width: double.infinity,
//             height: widget.h * 0.065,
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 colors: [widget.accentDim, widget.accent],
//                 begin: Alignment.centerLeft,
//                 end: Alignment.centerRight,
//               ),
//               borderRadius: BorderRadius.circular(16),
//               boxShadow: [
//                 BoxShadow(
//                   color: widget.accent.withOpacity(0.35),
//                   blurRadius: 20,
//                   offset: const Offset(0, 6),
//                 ),
//               ],
//             ),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 const Icon(
//                   Icons.check_circle_rounded,
//                   color: Colors.black,
//                   size: 20,
//                 ),
//                 const SizedBox(width: 8),
//                 const Text(
//                   "Confirm Ride",
//                   style: TextStyle(
//                     color: Colors.black,
//                     fontSize: 16,
//                     fontWeight: FontWeight.w800,
//                     letterSpacing: 0.2,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // PRESSABLE ICON BUTTON
// // ─────────────────────────────────────────────────────────────────────────────
// class _PressableIcon extends StatefulWidget {
//   final IconData icon;
//   final VoidCallback onTap;
//   final Color bg, color;
//   const _PressableIcon({
//     required this.icon,
//     required this.onTap,
//     required this.bg,
//     required this.color,
//   });
//
//   @override
//   State<_PressableIcon> createState() => _PressableIconState();
// }
//
// class _PressableIconState extends State<_PressableIcon> {
//   bool _pressed = false;
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTapDown: (_) => setState(() => _pressed = true),
//       onTapUp: (_) {
//         setState(() => _pressed = false);
//         widget.onTap();
//       },
//       onTapCancel: () => setState(() => _pressed = false),
//       child: AnimatedScale(
//         scale: _pressed ? 0.9 : 1.0,
//         duration: const Duration(milliseconds: 100),
//         child: Container(
//           width: 40,
//           height: 40,
//           margin: const EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: widget.bg,
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: Colors.white10),
//           ),
//           child: Icon(widget.icon, color: widget.color, size: 18),
//         ),
//       ),
//     );
//   }
// }
