import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/model/ride/AllFeature/earnings_model.dart';
import 'package:onpick/driver/controller/ride/earnings_controller.dart';
import 'package:onpick/network/app_config.dart';



/// DARK THEME COLORS
const Color _bg = Color(0xFF0F1012);
const Color _card = Color(0xFF1C1E21);
const Color _divider = Color(0xFF2A2D32);
const Color _t1 = Color(0xFFE8EAED);
const Color _t2 = Color(0xFF8E9199);

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  late final EarningsController controller;

  DateTime getWeekStart(DateTime date) {
    return date.subtract(Duration(days: date.weekday - 1));
  }

  DateTime getWeekEnd(DateTime date) {
    return date.add(Duration(days: 7 - date.weekday));
  }

  @override
  void initState() {
    super.initState();
    controller = Get.put(EarningsController());

    final now = DateTime.now();
    final weekStart = getWeekStart(now);
    final weekEnd = getWeekEnd(now);
    final userId = AppConfig.pref.getString("user_id")!;

    controller.loadWeeklyEarnings(
      driverId: userId,
      startDate: DateFormat('yyyy-MM-dd').format(weekStart),
      endDate: DateFormat('yyyy-MM-dd').format(weekEnd),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return Scaffold(
      backgroundColor: bg,

      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Get.back(),
          child:  Icon(Icons.arrow_back, color: t1),
        ),
        centerTitle: true,
        title:  Text(
          "Earnings",
          style: TextStyle(
            color: t1,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),

        actions: [
          IconButton(
            icon:  Icon(Icons.calendar_today_outlined, color: t1),
            onPressed: () async {
              final pickedDate = await showDatePicker(
                context: context,
                firstDate: DateTime.now().subtract(const Duration(days: 30)),
                lastDate: DateTime.now(),
                initialDate: DateTime.now(),
              );

              if (pickedDate != null) {
                final weekStart = getWeekStart(pickedDate);
                final weekEnd = getWeekEnd(pickedDate);

                controller.loadWeeklyEarnings(
                  driverId: "123e4567-e89b-12d3-a456-426614174000",
                  startDate: DateFormat('yyyy-MM-dd').format(weekStart),
                  endDate: DateFormat('yyyy-MM-dd').format(weekEnd),
                );
              }
            },
          ),
          const SizedBox(width: 10),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 10),

            /// Earnings Card
            Container(
              width: width,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _divider),
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Obx(
                        () => Text(
                          controller.selectedType.value == "all"
                              ? "Total Earnings"
                              : controller.selectedType.value.capitalizeFirst!,
                          style:  TextStyle(
                            color: t1,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                      PopupMenuButton<String>(
                        color: card,
                        onSelected: (value) {
                          controller.selectedType.value = value;
                          controller.applySelectedType();
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: "all",
                            child: Text("Select All"),
                          ),
                          PopupMenuItem(value: "trip", child: Text("Trip")),
                          PopupMenuItem(value: "order", child: Text("Order")),
                          PopupMenuItem(value: "parcel", child: Text("Parcel")),
                          PopupMenuItem(value: "rent", child: Text("Rent")),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: kPrimaryColor),
                          ),
                          child: Row(
                            children: [
                              Obx(
                                () => Text(
                                  controller.selectedType.value == "all"
                                      ? "All"
                                      : controller
                                            .selectedType
                                            .value
                                            .capitalizeFirst!,
                                  style: const TextStyle(
                                    color: kPrimaryColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.keyboard_arrow_down,
                                color: kPrimaryColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Obx(() {
                    return TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: controller.totalEarnings.value,
                      ),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return Text(
                          "\$${value.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            color: kPrimaryColor,
                          ),
                        );
                      },
                    );
                  }),

                  const SizedBox(height: 25),

                  /// Weekly Chart
                  Obx(
                    () => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: _daysBar(controller),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: _infoCard(title: "Total Trips", value: "21"),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _infoCard(title: "Online Hours", value: "8h 30m"),
                ),
              ],
            ),

            const SizedBox(height: 20),

            /// Last Payout
            Container(
              width: width,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: divider),
              ),

              child: Row(
                children: [
                  Container(
                    height: 45,
                    width: 45,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A2D32),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: kPrimaryColor,
                    ),
                  ),

                  const SizedBox(width: 15),

                   Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Last Payout",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: t1,
                          ),
                        ),

                        SizedBox(height: 4),

                        Text(
                          "\$250.50 on Oct 26, 2023",
                          style: TextStyle(color: _t2, fontSize: 14),
                        ),
                      ],
                    ),
                  ),

                  const Text(
                    "View History",
                    style: TextStyle(
                      color: kPrimaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 100),
          ],
        ),
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity,
            height: height * 0.07,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_balance_wallet, color: Colors.white),
                  SizedBox(width: 10),
                  Text(
                    "Cash Out",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _daysBar(EarningsController controller) {
    final weekDays = ["S", "M", "T", "W", "T", "F", "S"];
    const maxHeight = 140.0;

    double getDayValue(DayEarning d) {
      switch (controller.selectedType.value) {
        case "trip":
          return d.trip;
        case "order":
          return d.order;
        case "parcel":
          return d.parcel;
        case "rent":
          return d.rent;
        default:
          return d.total;
      }
    }

    final maxDayValue = controller.weeklyDays.isEmpty
        ? 1
        : controller.weeklyDays
              .map(getDayValue)
              .reduce((a, b) => a > b ? a : b);

    return List.generate(7, (index) {
      final dayData = controller.weeklyDays.firstWhereOrNull((d) {
        final dayIndex = d.date.weekday == 7 ? 0 : d.date.weekday;
        return dayIndex == index;
      });

      final height = dayData == null || maxDayValue == 0
          ? 20.0
          : (getDayValue(dayData) / maxDayValue) * maxHeight;

      final theme   = Theme.of(context);
      final bg      = theme.scaffoldBackgroundColor;
      final card    = theme.cardColor;
      final divider = theme.dividerColor;
      final t1      = theme.colorScheme.onSurface;
      final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
      return Column(
        children: [
          SizedBox(
            height: 130,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 450),
                height: height.clamp(20, maxHeight),
                width: 22,
                decoration: BoxDecoration(
                  color: dayData != null
                      ? kPrimaryColor
                      : const Color(0xFF2A2D32),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            weekDays[index],
            style:  TextStyle(
              color: t1,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    });
  }

  Widget _infoCard({required String title, required String value}) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style:  TextStyle(color: t1, fontSize: 16)),
          const SizedBox(height: 5),
          Text(
            value,
            style:  TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: t1,
            ),
          ),
        ],
      ),
    );
  }
}
