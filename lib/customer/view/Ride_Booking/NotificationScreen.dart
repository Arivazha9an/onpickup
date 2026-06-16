import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/utils/InternetChecker.dart';

const Color _amber = Color(0xFFFFA500);

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return ConnectivityChecker.checkInternetManagerWidget(
       Scaffold(
        backgroundColor: bg, // ✅ was hardcoded Color(0xFFF5F6FA)

        appBar: AppBar(
          backgroundColor: card, // ✅ was Colors.white
          elevation: 0.4,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: t1), // ✅ was Colors.black
            onPressed: () => Get.back(),
          ),
          centerTitle: true,
          title: Text(
            "Notifications",
            style: TextStyle(
              color: t1, // ✅ was Colors.black
              fontWeight: FontWeight.w600,
              fontSize: w * 0.053,
            ),
          ),
        ),

        body: Padding(
          padding: EdgeInsets.symmetric(horizontal: w * 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: h * 0.02),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "You have 2 unread notifications",
                    style: TextStyle(
                      color: t2, // ✅ was Colors.grey.shade600
                      fontSize: w * 0.035,
                    ),
                  ),
                  Text(
                    "Mark all as read",
                    style: TextStyle(
                      color: t1, // ✅ was Colors.black
                      fontWeight: FontWeight.w600,
                      fontSize: w * 0.035,
                    ),
                  ),
                ],
              ),

              SizedBox(height: h * 0.02),

              _item(
                w: w, h: h,
                card: card, t1: t1, t2: t2, // ✅ pass பண்றோம்
                isUnread: true,
                icon: Icons.directions_car_filled,
                iconColor: _amber,
                title: "Your ride is arriving",
                subtitle: "Daniel is 2 minutes away in a white sedan.",
                time: "1m ago",
              ),

              SizedBox(height: h * 0.015),

              _item(
                w: w, h: h,
                card: card, t1: t1, t2: t2,
                isUnread: true,
                icon: Icons.restaurant_menu,
                iconColor: _amber,
                title: "Order Delivered",
                subtitle: "Your order from 'The Pizza Place' has been delivered.",
                time: "2h ago",
              ),

              SizedBox(height: h * 0.015),

              _item(
                w: w, h: h,
                card: card, t1: t1, t2: t2,
                isUnread: false,
                icon: Icons.local_shipping_outlined,
                iconColor: t2, // ✅ was Colors.grey.shade600
                title: "Parcel Out for Delivery",
                subtitle: "Your package #XYZ-123 is on its way to the recipient.",
                time: "Yesterday",
              ),

              SizedBox(height: h * 0.015),

              _item(
                w: w, h: h,
                card: card, t1: t1, t2: t2,
                isUnread: false,
                icon: Icons.local_offer_outlined,
                iconColor: t2, // ✅ was Colors.grey.shade600
                title: "20% Off Your Next Ride",
                subtitle: "Use code SAVE20 before the end of the week.",
                time: "2 days ago",
              ),
            ],
          ),
        ),
      ),() {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (BuildContext context) => const NotificationScreen()),
      );
    },
    );
  }

  Widget _item({
    required double w,
    required double h,
    required Color card,   // ✅ added
    required Color t1,     // ✅ added
    required Color t2,     // ✅ added
    required bool isUnread,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String time,
  }) {
    return Container(
      padding: EdgeInsets.all(w * 0.04),
      decoration: BoxDecoration(
        color: card, // ✅ was Colors.white
        borderRadius: BorderRadius.circular(16),
        border: isUnread
            ? Border.all(color: _amber.withOpacity(0.4), width: 1.6) // ✅ was using 'card' variable by mistake
            : Border.all(color: t2.withOpacity(0.15), width: 1),
        boxShadow: [
          BoxShadow(
            color: t1.withOpacity(0.06), // ✅ was Colors.black12
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: isUnread
                  ? _amber.withOpacity(0.1)  // ✅ was hardcoded Color(0xFFEAF2FF)
                  : t1.withOpacity(0.06),    // ✅ was hardcoded Color(0xFFF0F1F4)
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),

          SizedBox(width: w * 0.035),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: w * 0.043,
                          fontWeight: FontWeight.w600,
                          color: t1, // ✅ was Colors.black
                        ),
                      ),
                    ),
                    Text(
                      time,
                      style: TextStyle(
                        fontSize: w * 0.034,
                        color: t2, // ✅ was Colors.grey
                      ),
                    ),
                  ],
                ),

                SizedBox(height: h * 0.005),

                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: w * 0.036,
                    color: t2, // ✅ was Colors.grey.shade700
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}