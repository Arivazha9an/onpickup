import 'package:flutter/material.dart';
import 'package:onpick/utils/InternetChecker.dart';

class DocumentsUnderReviewScreen extends StatelessWidget {
  const DocumentsUnderReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return ConnectivityChecker.checkInternetManagerWidget(
       Scaffold(
        backgroundColor: const Color(0xffF3F4F6),
        body: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: h * 0.10),
            Container(
              height: h * 0.12,
              width: h * 0.12,
              decoration: BoxDecoration(
                color: const Color(0xffD7E7FF),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  Icons.info_outline_rounded,
                  color: const Color(0xff0A84FF),
                  size: h * 0.06,
                ),
              ),
            ),

            SizedBox(height: h * 0.04),
            Text(
              "Documents Under\nReview",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: h * 0.035,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),

            SizedBox(height: h * 0.02),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: w * 0.12),
              child: Text(
                "Your documents have been received and are now being processed. We will notify you once the review is complete.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: h * 0.018,
                  color: Colors.black54,
                  height: 1.4,
                ),
              ),
            ),
            SizedBox(height: h * 0.25),
          ],
        ),

        bottomNavigationBar: Padding(
          padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
          child: SafeArea(
            child: SizedBox(
              height: h * 0.07,
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff0A84FF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {},
                child: const Text(
                  "Done",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ), () {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (BuildContext context) =>DocumentsUnderReviewScreen() ));
    });

  }
}
