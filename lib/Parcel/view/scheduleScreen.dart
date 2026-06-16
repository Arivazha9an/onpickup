// lib/screens/parcel/s6_schedule_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../const/colors.dart';
import '../../const/themes.dart';
import '../controller/parcelController.dart';
import 'fareScreen.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final ctrl = Get.find<ParcelController>();
  bool _isNow = true;
  DateTime _selectedTime = DateTime.now().add(const Duration(hours: 1));

  @override
  Widget build(BuildContext context) {
    final sh = MediaQuery
        .of(context)
        .size
        .height;
    final bottomPad = MediaQuery
        .of(context)
        .padding
        .bottom;

    // FIX: Use Scaffold with a Column (not SingleChildScrollView + Expanded).
    // The map is a fixed-height top half; the panel is a scrollable bottom half.
    return Scaffold(
      backgroundColor: kParcelBackground,
      body: Column(
        children: [
          // ── Map top half (fixed height) ──────────────────────
          SizedBox(
            height: sh * 0.45,
            child: Stack(
              children: [
                Obx(() =>
                    GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: ctrl.order.value.pickup?.latLng ??
                            ctrl.currentLocation.value,
                        zoom: 11,
                      ),
                      markers: ctrl.markers,
                      polylines: ctrl.polylines,
                      myLocationEnabled: false,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                      mapToolbarEnabled: false,
                      compassEnabled: false,
                    )),

                // Floating address bar
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => Get.back(),
                              child: const Icon(Icons.arrow_back,
                                  size: 20, color: kParcelText1),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Obx(() =>
                                      _AddressRow(
                                        dot: kPrimaryColor,
                                        text: ctrl.order.value.pickup
                                            ?.shortAddress ??
                                            '',
                                      )),
                                  const SizedBox(height: 2),
                                  Obx(() =>
                                      _AddressRow(
                                        dot: kDropRed,
                                        text: ctrl.order.value.dropoff
                                            ?.shortAddress ??
                                            '',
                                      )),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Schedule panel (fills remaining space, scrollable) ─
          Expanded(
            child: Container(
              color: Colors.white,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(24, 24, 24, bottomPad + 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'When to start the delivery',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: kParcelText1,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Now option
                    _ScheduleOption(
                      icon: Icons.access_time,
                      title: 'Now',
                      subtitle: 'Find a driver immediately',
                      isSelected: _isNow,
                      onTap: () => setState(() => _isNow = true),
                    ),
                    const SizedBox(height: 12),

                    // Later option
                    _ScheduleOption(
                      icon: Icons.calendar_today,
                      title: 'Later',
                      subtitle: 'Select date and time',
                      isSelected: !_isNow,
                      onTap: () => setState(() => _isNow = false),
                    ),

                    // Time picker
                    if (!_isNow) ...[
                      const SizedBox(height: 16),
                      Container(
                        height: 130,
                        decoration: BoxDecoration(
                          color: kParcelBackground,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        // FIX: give the Row children explicit widths via
                        // LayoutBuilder so _Column's ListView is bounded.
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              CupertinoDateTimePicker(
                                availableWidth: constraints.maxWidth,
                                initialDate: _selectedTime,
                                onChanged: (dt) =>
                                    setState(() => _selectedTime = dt),
                              ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () {
                          ctrl.setSchedule(
                            now: _isNow,
                            time: _isNow ? null : _selectedTime,
                          );
                          Get.to(() => const FareScreen());
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Next',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Date/time picker
// FIX: accepts availableWidth and gives each _Column a fixed SizedBox width,
// so the inner ListView always has a bounded horizontal constraint.
// ─────────────────────────────────────────────────────────────────────────────

class CupertinoDateTimePicker extends StatelessWidget {
  final DateTime initialDate;
  final ValueChanged<DateTime> onChanged;
  final double availableWidth;

  const CupertinoDateTimePicker({
    super.key,
    required this.initialDate,
    required this.onChanged,
    required this.availableWidth,
  });

  @override
  Widget build(BuildContext context) {
    // Divide available width across 4 columns with equal weight.
    final colW = (availableWidth - 48) / 4; // 48 = horizontal padding

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: colW,
            child: _Column(
              items: const ['Yesterday', 'Today', 'Tomorrow'],
              selected: 'Today',
              onSelected: (_) {},
            ),
          ),
          SizedBox(
            width: colW,
            child: _Column(
              items: List.generate(24, (i) => i.toString().padLeft(2, '0')),
              selected: initialDate.hour.toString().padLeft(2, '0'),
              onSelected: (_) {},
            ),
          ),
          SizedBox(
            width: colW,
            child: _Column(
              items: const ['00', '15', '30', '45'],
              selected: '00',
              onSelected: (_) {},
            ),
          ),
          SizedBox(
            width: colW,
            child: _Column(
              items: const ['AM', 'PM'],
              selected: initialDate.hour >= 12 ? 'PM' : 'AM',
              onSelected: (_) {},
            ),
          ),
        ],
      ),
    );
  }
}

class _Column extends StatefulWidget {
  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelected;

  const _Column({
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  @override
  State<_Column> createState() => _ColumnState();
}

class _ColumnState extends State<_Column> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    // FIX: shrinkWrap + NeverScrollableScrollPhysics inside a SizedBox
    // with a known width — no more unbounded constraint errors.
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: widget.items.length,
      itemBuilder: (context, index) {
        final item = widget.items[index];
        final isSel = item == _selected;
        return GestureDetector(
          onTap: () {
            setState(() => _selected = item);
            widget.onSelected(item);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Center(
              child: Text(
                item,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isSel ? 15 : 12,
                  fontWeight: isSel ? FontWeight.w800 : FontWeight.w400,
                  color: isSel ? kParcelText1 : kParcelText2,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _ScheduleOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _ScheduleOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? kPrimaryColor.withOpacity(0.05)
              : kParcelBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? kPrimaryColor : kParcelDivider,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: isSelected ? kPrimaryColor : kParcelText2,
                size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? kPrimaryColor : kParcelText1,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        color: kParcelText2, fontSize: 12),
                  ),
                ],
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? kPrimaryColor : Colors.transparent,
                border: Border.all(
                  color: isSelected ? kPrimaryColor : kParcelDivider,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressRow extends StatelessWidget {
  final Color dot;
  final String text;

  const _AddressRow({required this.dot, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
            width: 8,
            height: 8,
            decoration:
            BoxDecoration(color: dot, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: kParcelText1),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}