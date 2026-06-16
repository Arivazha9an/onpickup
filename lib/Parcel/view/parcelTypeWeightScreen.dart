// lib/screens/parcel/s5b_parcel_type_weight_screen.dart
//
// This screen is inserted BETWEEN SenderReceiverScreen and ScheduleScreen.
// Flow: SenderReceiver → ParcelTypeWeightScreen → ScheduleScreen
//
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../const/colors.dart';
import '../../const/themes.dart';
import '../controller/parcelController.dart';
import 'scheduleScreen.dart';

class ParcelTypeWeightScreen extends StatefulWidget {
  const ParcelTypeWeightScreen({super.key});

  @override
  State<ParcelTypeWeightScreen> createState() => _ParcelTypeWeightScreenState();
}

class _ParcelTypeWeightScreenState extends State<ParcelTypeWeightScreen> {
  final ctrl = Get.find<ParcelController>();

  // Local state mirrors controller until user taps Continue
  late String _selectedType;
  late double _weight;
  late String _selectedVehicle;

  @override
  void initState() {
    super.initState();
    _selectedType = ctrl.parcelType.value;
    _weight = ctrl.parcelWeight.value;
    _selectedVehicle = ctrl.vehicleType.value;
  }

  void _continue() {
    ctrl.setParcelType(_selectedType);
    ctrl.setParcelWeight(_weight);
    ctrl.setVehicleType(_selectedVehicle);
    Get.to(() => const ScheduleScreen());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kParcelBackground,
      appBar: AppBar(
        title: const Text('Parcel Details'),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: kParcelText1),
          onPressed: () => Get.back(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Parcel Type ──────────────────────────────────────
            _SectionHeader(title: 'What are you sending?'),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.0,
              ),
              itemCount: ParcelController.parcelTypes.length,
              itemBuilder: (_, i) {
                final pt = ParcelController.parcelTypes[i];
                final isSelected = _selectedType == pt['value'];
                return GestureDetector(
                  onTap: () => setState(() => _selectedType = pt['value']),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? kPrimaryColor.withOpacity(0.08)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? kPrimaryColor : kParcelDivider,
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(pt['icon']!, style: const TextStyle(fontSize: 26)),
                        const SizedBox(height: 6),
                        Text(
                          pt['label']!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? kPrimaryColor : kParcelText2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // ── Weight ───────────────────────────────────────────
            _SectionHeader(title: 'Approximate weight'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${_weight.toStringAsFixed(1)} kg',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: kParcelText1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: kPrimaryColor,
                      inactiveTrackColor: kParcelDivider,
                      thumbColor: kPrimaryColor,
                      overlayColor: kPrimaryColor.withOpacity(0.12),
                      trackHeight: 4,
                    ),
                    child: Slider(
                      value: _weight,
                      min: 0.5,
                      max: 30.0,
                      divisions: 59,
                      onChanged: (v) => setState(() => _weight = v),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text('0.5 kg', style: TextStyle(fontSize: 11, color: kParcelText2)),
                      Text('30 kg', style: TextStyle(fontSize: 11, color: kParcelText2)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Quick weight chips
                  Wrap(
                    spacing: 8,
                    children: [0.5, 1.0, 2.0, 5.0, 10.0].map((w) {
                      final isActive = _weight == w;
                      return GestureDetector(
                        onTap: () => setState(() => _weight = w),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: isActive
                                ? kPrimaryColor
                                : kParcelBackground,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${w}kg',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isActive ? Colors.white : kParcelText2,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Vehicle Type ──────────────────────────────────────
            _SectionHeader(title: 'Preferred vehicle'),
            const SizedBox(height: 12),
            Row(
              children: ParcelController.vehicleTypes.map((vt) {
                final isSelected = _selectedVehicle == vt['value'];
                return Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        setState(() => _selectedVehicle = vt['value']),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? kPrimaryColor.withOpacity(0.08)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? kPrimaryColor : kParcelDivider,
                          width: isSelected ? 1.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(vt['icon']!,
                              style: const TextStyle(fontSize: 22)),
                          const SizedBox(height: 6),
                          Text(
                            vt['label']!,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? kPrimaryColor : kParcelText2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 32),

            // ── Continue Button ───────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _continue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: kParcelText1,
      ),
    );
  }
}