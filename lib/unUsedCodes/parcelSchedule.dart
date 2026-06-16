// // lib/customer/view/Parcel/parcel_schedule.dart
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import 'model.dart';
//
//
// class ParcelScheduleScreen extends StatefulWidget {
//   const ParcelScheduleScreen({super.key});
//
//   @override
//   State<ParcelScheduleScreen> createState() => _ParcelScheduleScreenState();
// }
//
// class _ParcelScheduleScreenState extends State<ParcelScheduleScreen> {
//   int _sendOption = 0; // 0 = Now, 1 = Later
//   DateTime _selectedDate =
//   DateTime.now().add(const Duration(hours: 2));
//   TimeOfDay _selectedTime = TimeOfDay.now();
//
//   Future<void> _pickDate() async {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     final d = await showDatePicker(
//       context: context,
//       initialDate: _selectedDate,
//       firstDate: DateTime.now(),
//       lastDate: DateTime.now().add(const Duration(days: 30)),
//       builder: (ctx, child) => Theme(
//         data: Theme.of(ctx).copyWith(
//           colorScheme: isDark
//               ? const ColorScheme.dark(primary: kParcelPrimary)
//               : const ColorScheme.light(primary: kParcelPrimary),
//         ),
//         child: child!,
//       ),
//     );
//     if (d != null) setState(() => _selectedDate = d);
//   }
//
//   Future<void> _pickTime() async {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     final t = await showTimePicker(
//       context: context,
//       initialTime: _selectedTime,
//       builder: (ctx, child) => Theme(
//         data: Theme.of(ctx).copyWith(
//           colorScheme: isDark
//               ? const ColorScheme.dark(primary: kParcelPrimary)
//               : const ColorScheme.light(primary: kParcelPrimary),
//         ),
//         child: child!,
//       ),
//     );
//     if (t != null) setState(() => _selectedTime = t);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final bg   = Theme.of(context).scaffoldBackgroundColor;
//     final card = Theme.of(context).cardColor;
//     final t1   = Theme.of(context).colorScheme.onSurface;
//     final t2   = t1.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: ParcelAppBar(title: 'Schedule Pickup'),
//       body: Padding(
//         padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('When to pickup?',
//                 style: TextStyle(
//                     color: t1, fontSize: 18, fontWeight: FontWeight.w700)),
//             const SizedBox(height: 4),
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
//               const SizedBox(height: 28),
//               Text('Select Date & Time',
//                   style: TextStyle(
//                       color: t1, fontSize: 15, fontWeight: FontWeight.w700)),
//               const SizedBox(height: 14),
//
//               // Date picker
//               GestureDetector(
//                 onTap: _pickDate,
//                 child: ParcelSectionCard(
//                   child: Row(children: [
//                     Container(
//                       padding: const EdgeInsets.all(10),
//                       decoration: BoxDecoration(
//                           color: kParcelPrimary.withOpacity(0.12),
//                           borderRadius: BorderRadius.circular(10)),
//                       child: const Icon(Icons.calendar_month_rounded,
//                           color: kParcelPrimary, size: 22),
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
//                                 '${_selectedDate.day.toString().padLeft(2, '0')}/'
//                                     '${_selectedDate.month.toString().padLeft(2, '0')}/'
//                                     '${_selectedDate.year}',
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
//                 child: ParcelSectionCard(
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
//               const SizedBox(height: 16),
//
//               // Quick slots
//               Text('Quick Select',
//                   style: TextStyle(color: t2, fontSize: 13)),
//               const SizedBox(height: 10),
//               Wrap(
//                 spacing: 8,
//                 runSpacing: 8,
//                 children: [
//                   '30 min',
//                   '1 hour',
//                   '2 hours',
//                   'Tomorrow 9AM',
//                 ]
//                     .map((s) => GestureDetector(
//                   onTap: () => HapticFeedback.selectionClick(),
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 14, vertical: 8),
//                     decoration: BoxDecoration(
//                       color: card,
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(
//                           color: Theme.of(context).dividerColor),
//                     ),
//                     child: Text(s,
//                         style: TextStyle(
//                             color: t1,
//                             fontSize: 12,
//                             fontWeight: FontWeight.w600)),
//                   ),
//                 ))
//                     .toList(),
//               ),
//             ],
//
//             const Spacer(),
//             ParcelOrangeButton(
//               label: 'Continue  →',
//               onTap: () =>
//                   Navigator.pushNamed(context, ParcelRoutes.fare),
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
//
//   const _ScheduleOption({
//     required this.icon,
//     required this.label,
//     required this.sub,
//     required this.selected,
//     required this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final card = Theme.of(context).cardColor;
//     final t1   = Theme.of(context).colorScheme.onSurface;
//     final t2   = t1.withOpacity(0.5);
//
//     return GestureDetector(
//       onTap: () {
//         HapticFeedback.selectionClick();
//         onTap();
//       },
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 180),
//         padding: const EdgeInsets.all(18),
//         decoration: BoxDecoration(
//           color: selected ? kParcelPrimary.withOpacity(0.10) : card,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(
//               color: selected ? kParcelPrimary : Theme.of(context).dividerColor,
//               width: selected ? 2 : 1),
//         ),
//         child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Icon(icon,
//                   color: selected ? kParcelPrimary : t2, size: 28),
//               const SizedBox(height: 10),
//               Text(label,
//                   style: TextStyle(
//                       color: t1, fontWeight: FontWeight.w700, fontSize: 14)),
//               const SizedBox(height: 3),
//               Text(sub, style: TextStyle(color: t2, fontSize: 12)),
//             ]),
//       ),
//     );
//   }
// }