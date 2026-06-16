import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';

class RideSummaryScreen extends StatelessWidget {
  const RideSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F5FA),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Ride Summary",
          style: TextStyle(
            fontSize: width * 0.055,
            color: Colors.black,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: width * 0.06),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: height * 0.03),

            // Total Earnings Label
            Text(
              "Total Earnings",
              style: TextStyle(
                fontSize: width * 0.045,
                color: Colors.grey.shade600,
              ),
            ),

            SizedBox(height: height * 0.01),

            Text(
              "\$25.50",
              style: TextStyle(
                fontSize: width * 0.12,
                fontWeight: FontWeight.bold,
                color: kPrimaryColor,
              ),
            ),

            SizedBox(height: height * 0.04),

            Container(
              width: double.infinity,
              padding: EdgeInsets.all(width * 0.06),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12.withOpacity(0.05),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Fare Details",
                    style: TextStyle(
                      fontSize: width * 0.05,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),

                  SizedBox(height: height * 0.02),
                  _rowItem("Base Fare", "\$5.00", width),
                  _divider(),
                  _rowItem("Distance Fare (12.5 mi)", "\$15.00", width),
                  _divider(),
                  _rowItem("Time Fare (20 min)", "\$7.50", width),
                  _divider(),
                  Text(
                    "Subtotal",
                    style: TextStyle(
                      fontSize: width * 0.045,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: height * 0.006),
                  _rowItem("", "\$27.50", width),
                  _divider(),

                  _rowItem("Service Fee", "-\$2.00", width),
                ],
              ),
            ),

            const Spacer(),

            SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: height * 0.075,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    "Confirm Completion",
                    style: TextStyle(
                      fontSize: width * 0.05,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),

            SizedBox(height: height * 0.03),
          ],
        ),
      ),
    );
  }

  Widget _rowItem(String title, String value, double width) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: width * 0.02),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: width * 0.042,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: width * 0.045,
              color: Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return const Divider(height: 8, thickness: 1, color: Color(0xFFE8E8E8));
  }
}
