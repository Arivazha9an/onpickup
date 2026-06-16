import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/customer/view/homescreen.dart' hide kPrimaryColor;

class RidePaymentSuccessfulScreen extends StatelessWidget {
  const RidePaymentSuccessfulScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        // backgroundColor: Colors.white,
        backgroundColor: bg,
        // elevation: 0.3,
        automaticallyImplyLeading: false,
        actions: [
          GestureDetector(
            onTap: () {
              Get.offAll(() => HomeScreen());
            },
            child:  Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  "Done",
                  style: TextStyle(
                    color: t1,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.08),
        child: Column(
          children: [
            SizedBox(height: screenHeight * 0.04),

            Container(
              height: 95,
              width: 95,
              decoration: BoxDecoration(
                //color: Color(0xff003DFF),
                color: kPrimaryColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 45),
            ),
            SizedBox(height: screenHeight * 0.03),
            Text(
              "Payment Successful",
              style: TextStyle(
                fontSize: screenWidth * 0.065,
                fontWeight: FontWeight.w700,
                color: t1,
              ),
            ),

            SizedBox(height: screenHeight * 0.008),

             Text(
              "Your payment for the ride has been processed\nsuccessfully.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.4, color: t2),
            ),

            SizedBox(height: screenHeight * 0.04),

            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: screenWidth * 0.05,
                vertical: screenHeight * 0.022,
              ),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _rowItem("Total Amount Paid", "\$15.50", screenWidth),
                  SizedBox(height: screenHeight * 0.018),
                  _rowItem(
                    "Transaction\nDate",
                    "Oct 26, 2023, 10:30 AM",
                    screenWidth,
                  ),
                  SizedBox(height: screenHeight * 0.018),
                  _rowItem("Payment Method", "Visa **** 4242", screenWidth),
                  SizedBox(height: screenHeight * 0.018),
                  _rowItem("Ride", "Trip to Downtown", screenWidth),
                ],
              ),
            ),

            const Spacer(),

            SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: screenHeight * 0.072,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: () {
                    Get.offAll(() => HomeScreen());
                  },
                  // child: const Text(
                  //   "Continue",
                  //   style: TextStyle(
                  //     color: Colors.white,
                  //     fontSize: 17,
                  //     fontWeight: FontWeight.w600,
                  //   ),
                  // ),
                  child: const Text(
                    "Done",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),

            SizedBox(height: screenHeight * 0.018),
          ],
        ),
      ),
    );
  }

  Widget _rowItem(String title, String value, double screenWidth) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: screenWidth * 0.38,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
